terraform{
  required_version=">=0.15"
  required_providers{
    proxmox={
      source="Telmate/proxmox"
      version="3.0.2-rc03"
    }
  }
}

provider "proxmox" {
  #Proxmox API endpoint, including port and /api2/json suffix
  pm_api_url="https://systemsec-23.cs.pdx.edu:8006/api2/json"
  pm_tls_insecure=true
  #pm_debug=true
}
