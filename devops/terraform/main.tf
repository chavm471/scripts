
#FreeBSD VM
resource "proxmox_vm_qemu" "freebsd" {
  name = "freebsd"
  description = ""
  target_node = "systemsec-23"
  clone = "template-freebsd"
  
  #VM resources
  cpu {
    cores = 2
    sockets = 1
  }
  memory = 2048
  agent = 1
  scsihw = "virtio-scsi-pci"

  bios = "seabios"
  machine = "q35"

  os_type = "cloud-init"
  ipconfig0 = "ip=dhcp"
  ciupgrade = true
  cicustom = "vendor=local:snippets/freebsd.yaml"
  ciuser = "student"
  cipassword = "student"

  #---NICs ---
  network {
    id = 0
    model = "e1000"
    bridge = "vnet0"
  }

  network {
    id = 1
    model = "e1000"
    bridge = "internal"
  }

  #---Disks---
  disk {
    slot = "ide2"
    type = "cloudinit"
    storage = "local-lvm"
  }
  disk {
    slot = "virtio0"
    storage = "local-lvm"
    size = "32G"
  }

  serial {
    id = 0
    type = "socket"
  }
}
#*********UBUNTU VM**********************************
resource "proxmox_vm_qemu" "ubuntu1" {
  name = "ubuntu1"
  description = "ubuntu vm"
  target_node = "systemsec-23"
  clone = "template-ubuntu-24.04"
  agent = 1

  memory = 4096
  scsihw = "virtio-scsi-pci"
  os_type = "cloudinit"
  ipconfig0 = "ip=dhcp"
  cicustom = "vendor=local:snippets/vendor.yaml"
  ciuser = "student"
  cipassword = "student"

  bootdisk = "virtio0"
  
  cpu {
    cores = 2
    sockets = 1
  }
  network {
    id = 0
    model = "virtio"
    bridge = "internal"
  }

  disk {
    slot = "ide2"
    type = "cloudinit"
    storage = "local-lvm"
  }
  disk {
    slot = "virtio0"
    storage = "local-lvm"
    size = "32G"
  }
  serial {
    id = 0
    type = "socket"
  }
}

  resource "proxmox_vm_qemu" "ubuntu2" {
  name = "ubuntu2"
  description = "ubuntu vm"
  target_node = "systemsec-23"
  clone = "template-ubuntu-24.04"
  agent = 1

  memory = 4096
  scsihw = "virtio-scsi-pci"
  os_type = "cloudinit"
  ipconfig0 = "ip=dhcp"
  cicustom = "vendor=local:snippets/vendor.yaml"
  ciuser = "student"
  cipassword = "student"

  bootdisk = "virtio0"
  
  cpu {
    cores = 2
    sockets = 1
  }
  network {
    id = 0
    model = "virtio"
    bridge = "internal"
  }

  disk {
    slot = "ide2"
    type = "cloudinit"
    storage = "local-lvm"
  }
  disk {
    slot = "virtio0"
    storage = "local-lvm"
    size = "32G"
  }
  serial {
    id = 0
    type = "socket"
  }
}
