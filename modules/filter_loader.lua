-- filter_loader.lua
--
-- Builds the filter list from the registry and the declarative bundles.
--
-- This module and the two it loads are read from an explicit path, never with
-- require: package.path reaches directories the user controls. `...` is the
-- modules directory; the default is the one beside the running script.

local modules_dir = ... or
  ((PANDOC_SCRIPT_FILE:match("(.*[/\\])") or "./") .. "modules/")

-- `error` is redefined by the filters and does not raise.
local function fail_(msg)
  assert(false, "quarto-host-profile: " .. msg)
end

local function load_module(name)
  local chunk, err = loadfile(modules_dir .. name)
  if not chunk then
    fail_("cannot load " .. name .. ": " .. tostring(err))
  end
  local module = chunk()
  if module == nil then
    fail_(name .. " returned nothing")
  end
  return module
end

local new_registry = load_module("filter_registry.lua")
local default_groups = load_module("default_groups.lua")

-- When set, `build` writes the resolved list and the registry there as JSON.
local dump_path = os.getenv("QUARTO_HOST_DUMP")

local loader = {
  -- The order in which the segments' filters are constructed, which is not the
  -- order in which they run.
  construction_order = {
    "init", "normalize", "pre", "post", "finalize", "layout", "crossref"
  },
  default_groups = default_groups,
}

function loader.new_registry()
  return new_registry(fail_)
end

-- A user-filter entry point, placed between segments by the caller.
function loader.marker(name, make)
  return { marker = name, make = make }
end

local function write_dump(assembly, registry, resolved)
  local json = pandoc.json
  local list = pandoc.List({})
  local function row(name, display_name, kind, spec, plural, members)
    list:insert({
      name = name,
      display_name = display_name,
      kind = kind,
      members = members,
      traverser = spec.traverser or json.null,
      flags = pandoc.List(spec.flags or {}),
      plural = plural,
    })
  end
  for _, part in ipairs(assembly) do
    if type(part) == "string" then
      for _, item in ipairs(resolved[part]) do
        local spec, members = item.spec, nil
        if item.members then
          members = pandoc.List({})
          for _, member in ipairs(item.members) do
            members:insert(spec.name .. "/" .. member.name)
          end
        end
        row(spec.name, spec.display_name or spec.name, "entry", spec,
          spec.plural == true, members)
      end
    elseif part.entries then
      for _, entry in ipairs(part.entries) do
        row(entry.name, entry.name, "entry", entry, entry.filters ~= nil)
      end
    else
      row(part.marker, part.marker, "marker", {}, false)
    end
  end
  local out = assert(io.open(dump_path, "w"))
  out:write(json.encode({
    format = FORMAT,
    has_profile = false,
    registry = registry:rows(loader.construction_order),
    list = list,
  }))
  out:close()
end

-- `assembly` is the list in running order. Each part is a segment name, a
-- marker, or `{ entries = ... }` with entries that are already built.
-- `opts.groups` replaces the default groups, for tests.
function loader.build(assembly, opts)
  local groups = opts and opts.groups or default_groups()
  local registry = loader.new_registry()
  for _, segment in ipairs(loader.construction_order) do
    for _, spec in ipairs(groups[segment] or {}) do
      registry:add_default(spec, segment)
    end
  end
  registry.sealed = true

  local resolved = {}
  for _, segment in ipairs(loader.construction_order) do
    resolved[segment] = registry:resolve(registry:names(segment), segment)
  end
  for _, part in ipairs(assembly) do
    if type(part) == "string" and resolved[part] == nil then
      fail_("unknown segment '" .. part .. "'")
    end
  end

  if dump_path and dump_path ~= "" then
    write_dump(assembly, registry, resolved)
  end

  -- every segment is built, also one the assembly leaves out
  local built = {}
  for _, segment in ipairs(loader.construction_order) do
    built[segment] = registry:materialize_all(resolved[segment])
  end

  local list = {}
  for _, part in ipairs(assembly) do
    if type(part) == "string" then
      for _, entry in ipairs(built[part]) do table.insert(list, entry) end
    elseif part.entries then
      for _, entry in ipairs(part.entries) do table.insert(list, entry) end
    else
      table.insert(list, { name = part.marker, filter = part.make and part.make() or {} })
    end
  end
  return list
end

-- Validates and builds one list of specs, outside any assembly.
function loader.materialize_specs(specs)
  local registry = loader.new_registry()
  for _, spec in ipairs(specs) do
    registry:add_default(spec, "specs")
  end
  registry.sealed = true
  return registry:materialize_all(registry:resolve(registry:names("specs"), "specs"))
end

return loader
