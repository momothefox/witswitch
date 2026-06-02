#!/usr/bin/lua
package.path = "/usr/lib/lua/?.lua;/usr/lib/lua/?/init.lua;" .. package.path

local i18n = require "luci.i18n"
i18n.setlanguage("ar")

local terms = {
	"Bridge", "Port", "Save & Apply", "Settings", "Network", "Add VLAN",
	"VLAN ID", "Forward delay", "Hello time", "Max age", "Priority",
	"Source", "Destination", "Label", "Admin", "Enable", "Cancel",
	"Delete", "Actions", "Remove", "Unknown", "Warning", "Broadcast",
	"Status", "enabled", "disabled", "Up", "Down", "RX", "TX",
	"Mirror source port", "Mirror monitor port", "Bridge VLAN filtering",
	"Enable <abbr title=\"Spanning Tree Protocol\">STP</abbr>",
	"Enables the Spanning Tree Protocol on this bridge",
	"Access Point Isolation", "Interfaces", "Devices", "Firewall",
	"DHCP", "IGMP", "Ingress", "Egress", "Both", "Direction",
	"Duplex", "Speed", "Linked", "optional", "Confirm", "Refresh",
	"Apply", "Save", "Switch", "VLAN", "Trunk", "Access", "Trusted",
	"QoS", "Rate", "Isolation", "Mirror", "Spanning Tree",
	"Management", "Platform", "Detected", "Neighbor", "Via", "Age"
}

for _, t in ipairs(terms) do
	print(t .. "\t" .. i18n.translate(t))
end
