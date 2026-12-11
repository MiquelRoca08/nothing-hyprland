-- Shared input volume per card.
--
-- WirePlumber stores the volume per route (port): on the laptop's codec the
-- internal mic and the jack mic are two routes of the same source, so when a
-- jack is plugged in (or the card boots on the other port) the source jumps to
-- that route's own volume, and a route that was never adjusted starts at
-- device.routes.default-source-volume (100%).
--
-- This script remembers the last input volume the user set on each card
-- (state file ~/.local/state/wireplumber/shared-input-volume) and applies it
-- to whichever input route gets selected, so the gain follows the card.

cutils = require ("common-utils")
devinfo = require ("device-info-cache")
log = Log.open_topic ("s-device")

local state = State ("shared-input-volume")
local state_table = state:load ()

-- Per "<device name>:<route device id>": the input route seen with save=false.
-- apply-routes sets routes with save=false and the driver flips it to true
-- when the volume is changed by hand, so a volume is only stored once the
-- route has been seen unsaved (after WirePlumber restored it) and then saved.
-- On startup the driver reports the route with its init volume (100%) and
-- save=true before the restore: that one must not be stored.
local restored_route = {}

-- Before apply-routes: put the card's input volume on the selected routes
SimpleEventHook {
  name = "custom/apply-shared-input-volume",
  after = { "device/apply-route-props" },
  before = { "device/apply-routes" },
  interests = {
    EventInterest {
      Constraint { "event.type", "=", "select-routes" },
    },
  },
  execute = function (event)
    local device = event:get_subject ()
    local selected_routes = event:get_data ("selected-routes")
    local dev_info = devinfo:get_device_info (device)
    if not selected_routes or not dev_info then
      return
    end

    local stored = tonumber (state_table [dev_info.name])
    if not stored then
      return
    end

    local new_selected_routes = {}
    local changed = false
    for device_id, route in pairs (selected_routes) do
      local r = Json.Raw (route):parse ()
      local route_info = devinfo.find_route_info (dev_info, r, false)
      if route_info and route_info.direction == "Input" then
        r.props = r.props or {}
        local vols = {}
        for i = 1, math.max (1, #(r.props.channelVolumes or {})) do
          vols [i] = stored
        end
        r.props.channelVolumes = Json.Array (vols)
        if r.props.channelMap then
          r.props.channelMap = Json.Array (r.props.channelMap)
        end
        if r.props.iec958Codecs then
          r.props.iec958Codecs = Json.Array (r.props.iec958Codecs)
        end
        local json = Json.Object { index = r.index, props = Json.Object (r.props) }
        new_selected_routes [device_id] = json:to_string ()
        changed = true
        log:info (device, string.format ("input route %s: shared volume %f",
            route_info.name, stored))
      else
        new_selected_routes [device_id] = route
      end
    end

    if changed then
      event:set_data ("selected-routes", new_selected_routes)
    end
  end
}:register ()

-- On Route changes: store the input volume the user set on the active route
SimpleEventHook {
  name = "custom/store-shared-input-volume",
  interests = {
    EventInterest {
      Constraint { "event.type", "=", "device-params-changed" },
      Constraint { "event.subject.param-id", "=", "Route" },
    },
  },
  execute = function (event)
    local device = event:get_subject ()
    local dev_info = devinfo:get_device_info (device)
    if not dev_info then
      return
    end

    for p in device:iterate_params ("Route") do
      local route = cutils.parseParam (p, "Route")
      if route and route.direction == "Input" then
        local key = dev_info.name .. ":" .. tostring (route.device)
        local props = route.props and route.props.properties
        if restored_route [key] ~= route.name then
          restored_route [key] = (not route.save) and route.name or nil
        elseif route.save and route.available ~= "no"
            and props and props.channelVolumes then
          local v = 0
          for _, cv in ipairs (props.channelVolumes) do
            v = math.max (v, cv)
          end
          if tonumber (state_table [dev_info.name]) ~= v then
            state_table [dev_info.name] = tostring (v)
            state:save_after_timeout (state_table)
          end
        end
      end
    end
  end
}:register ()
