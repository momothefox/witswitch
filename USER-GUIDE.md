# Wit-Switch — what this app does

Use **Network → Wit-Switch** in the router web interface to manage the **built-in Ethernet switch** (LAN ports). This app is for switch ports such as `lan1`, `lan2`, … — not for Wi‑Fi, internet (WAN), or firewall settings.

Each section on the page includes short **how-to** steps. Read them before changing settings, especially VLANs.

---

## At a glance

With this app you can:

- See which ports are connected, their speed, and traffic counters  
- Name ports for easier identification  
- Turn ports on or off  
- Set up **VLANs** (separate networks on the same switch)  
- Copy port traffic to a monitor port (for troubleshooting)  
- Limit how fast a port can send or receive traffic  
- Block ports from talking to each other  
- Block rogue DHCP servers, improve multicast, and limit broadcast storms  
- See **LLDP** neighbors (other switches/devices on each port)  
- Turn on **spanning tree** to help prevent network loops  

---

## Platform

Shows which switch hardware and firmware target the router is using. If the device is not a supported managed switch platform, a warning may appear.

---

## Settings

- **Bridge** — the internal network bridge the switch uses (usually `br-lan`).  
- **Management VLAN** — optional. If you set this, the app warns you before you remove that VLAN so you do not accidentally cut off access. It does **not** move the router’s IP address for you.  
- **VLAN filtering** — shows whether VLAN separation is active on the bridge.

---

## Port Status

Live view of every switch port:

| Column | Meaning |
|--------|---------|
| Port | Port name (e.g. lan1) |
| Label | Your custom name, if set |
| Admin | Whether the port is enabled in software |
| Link | Whether a cable/device is connected |
| Speed / Duplex | Link speed when connected |
| RX / TX | Amount of traffic on the port |

The table updates automatically every few seconds.

---

## Port Labels

Give ports friendly names (e.g. “Reception”, “Camera 1”). Names appear in Port Status only. They do not change how the network is wired or configured.

---

## Port Control

- Turn a port **on** or **off** (admin up/down).  
- See which speeds the port supports (information only).  

**Warning:** Turning off the port you use to reach the router (or the WAN port) can disconnect you. Keep another way in (serial console or another port) before disabling ports.

---

## VLAN Matrix

Split the switch into **VLANs** (virtual LANs) — separate broadcast domains on the same hardware.

For each port and VLAN you choose:

- **Access** — devices on this port belong to this VLAN (untagged traffic). Typical for PCs, phones, APs.  
- **Trunk** — port carries multiple VLANs with tags. Typical for uplinks to another switch.  
- **Empty** — port is not in that VLAN.

**Steps:** add a VLAN ID → assign ports → **Save & Apply** at the bottom of the page.

**Important:** Wrong VLAN settings can lock you out of the web interface. Have console or another access method ready before the first VLAN change.

---

## Port Mirroring

Send a copy of traffic from one port to another — useful when connecting a PC running a packet analyzer.

- **Source** — port to watch  
- **Destination** — port where the copy is sent  
- **Direction** — both ways, incoming only, or outgoing only  

This is done in software on the router; it is not a hardware mirror port on a large managed switch.

---

## Rate Limits (QoS)

Limit how much traffic (in **Mbit/s**) a port can receive or send. Set a direction to **0** to leave that direction unlimited.

Useful to cap a heavy user port or protect the CPU on busy links. This is software limiting, not hardware switch QoS.

---

## Port Isolation

When a port is **isolated**, it cannot send traffic directly to other ports on the same bridge. Devices on that port cannot reach other LAN ports (only what the router allows through routing).

Common uses: guest ports, hotel rooms, APs where clients must not see each other on the wire.

---

## L2 Security

### DHCP Guard

Stops **rogue DHCP servers** on LAN ports from handing out IP addresses.

- Turn **DHCP guard** on.  
- Mark a port **Trusted** only if a real DHCP server is plugged into that port.  
- The router’s own DHCP is not blocked.

### IGMP Snooping

Reduces unnecessary multicast traffic flooded to all ports. Enable **IGMP querier** only if nothing else on the network acts as querier.

### Broadcast Storm Control

Limits how much **broadcast** traffic each port can send. Helps when a device or loop is flooding the network.

---

## LLDP Neighbors

**LLDP** discovers what is connected to each port (switch name, remote port, etc.).

- Turn LLDP **on** to start discovery.  
- Use **Refresh neighbors** to update the table.  
- Empty rows mean no neighbor detected on that port (normal if nothing speaks LLDP).

---

## Spanning Tree (STP)

Helps prevent **network loops** when switches are linked in a ring or with multiple paths.

- Enable STP if loops are possible.  
- Timer values are in centiseconds (1500 = 15 seconds) unless you know you need to change them.  
- On a simple single switch with no loops, STP has little effect but is safe to leave on.

---

## What this app does **not** do

| Not included | Where to configure instead |
|--------------|----------------------------|
| Wi‑Fi | Standard LuCI wireless pages |
| Internet / WAN | Network → Interfaces |
| Firewall | Network → Firewall |
| DHCP server for the LAN | Network → DHCP |
| Port login (802.1X) | Not available in this app |
| SNMP management | Not available in this app |
| Link aggregation (LACP) | Not available in this app |
| Old switches using legacy “swconfig” | Not supported — DSA only |

---

## After reboot

Switch settings saved through this app (mirroring, rate limits, isolation, security, LLDP, labels, admin state, STP) are **restored automatically** when the router starts.

VLAN settings are stored in the main network configuration and are also kept across reboots.

---

## Need help?

- Use the **how-to** text under each section on the Wit-Switch page.  
- For wrong VLAN or port changes: use serial console or physical access to fix `/etc/config/network` if you are locked out.  
- This app requires **OpenWrt with DSA** on supported MediaTek or Qualcomm IPQ hardware.
