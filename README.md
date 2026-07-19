# 🚗 BSRP Garage

A modern and optimized vehicle storage system built exclusively for the **BSRP Framework**.

BSRP Garage provides players with a clean and reliable garage experience, allowing them to store, retrieve, and manage their vehicles through a seamless integration with the BSRP ecosystem.

Designed with performance, customization, and future expansion in mind, BSRP Garage delivers a smooth vehicle management experience for FiveM servers.

---

## 📌 Features

✅ Fully integrated with **BSRP Framework**
✅ Vehicle storage system
✅ Vehicle retrieval system
✅ Organized garage management
✅ Optimized performance
✅ Lightweight resource usage
✅ Easy configuration
✅ Designed for future BSRP expansions

---

## 🔗 Requirements

This resource requires:

* **BSRP Framework**

  * Repository: https://github.com/BSRPFreeRoam/BSRP-FrameWork

* FiveM Server

* GTA V

* OneSync Recommended

---

## 📥 Installation

### 1. Download

Download or clone the resource into your server resources folder:

```bash
cd resources
git clone https://github.com/BSRPFreeRoam/BSRP-Garage.git
```

---

### 2. Add to `server.cfg`

Add the following:

```cfg
ensure BSRP-Garage
```

Make sure the **BSRP Framework** starts before this resource:

```cfg
ensure BSRP-FrameWork
ensure BSRP-Garage
```

---

## ⚙️ Configuration

All settings can be found inside:

```text
config.lua
```

Example:

```lua
Config = {}

Config.EnableGarage = true

Config.SpawnVehicle = true

Config.StoreVehicle = true

Config.GarageBlips = true
```

---

## 🎨 Customization

You can customize:

* Garage locations
* Vehicle spawn points
* Blips
* Notifications
* Storage settings
* UI options
* Vehicle behaviour

Modify the configuration files to match your server's branding and gameplay style.

---

## 🖥️ Framework Integration

BSRP Garage is designed specifically for:

* BSRP Framework
* BSRP Vehicle Systems
* BSRP Speedometer
* Future BSRP resources

The resource integrates directly with the BSRP ecosystem to provide a consistent, modern, and optimized vehicle management experience.
