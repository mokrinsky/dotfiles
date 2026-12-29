{ name, vm }:
{ lib, ... }:
let
  datacenter_id = "\${data.vsphere_datacenter.this.id}";
  datastoreId = datastore: "\${data.vsphere_datastore.this[\"${datastore}\"].id}";
  networkId = network: "\${data.vsphere_network.this[\"${network}\"].id}";

  lookup = names: {
    for_each = lib.genAttrs names lib.id;
    name = "\${each.value}";
    inherit datacenter_id;
  };
in
{
  terraform = {
    required_providers.vsphere = {
      source = "vmware/vsphere";
      version = "~> 2.18";
    };
    backend.consul = {
      address = "consul.mokrinsky.com";
      scheme = "https";
      path = "terraform/vmware/${name}.tfstate";
      gzip = true;
    };
  };

  provider.vsphere.allow_unverified_ssl = true;

  data = {
    vsphere_datacenter.this.name = vm.datacenter;
    vsphere_host.this = {
      name = vm.host;
      inherit datacenter_id;
    };
    vsphere_datastore.this = lookup (
      [ vm.datastore ] ++ map (d: d.datastore) vm.disks ++ lib.optional vm.iso.enable vm.iso.datastore
    );
    vsphere_network.this = lookup (map (n: n.name) vm.networks);
  };

  resource.vsphere_virtual_machine.vm = lib.recursiveUpdate {
    inherit (vm) name firmware memory;
    num_cpus = vm.cpus;
    guest_id = vm.guestId;
    resource_pool_id = "\${data.vsphere_host.this.resource_pool_id}";
    datastore_id = datastoreId vm.datastore;
    scsi_type = "pvscsi";

    wait_for_guest_net_timeout = 10;

    disk = lib.imap0 (i: d: {
      label = "disk${toString i}";
      unit_number = i;
      inherit (d) size;
      thin_provisioned = d.thin;
      datastore_id = datastoreId d.datastore;
    }) vm.disks;

    network_interface = map (
      n:
      {
        network_id = networkId n.name;
        adapter_type = "vmxnet3";
      }
      // lib.optionalAttrs (n.mac != null) {
        use_static_mac = true;
        mac_address = n.mac;
      }
    ) vm.networks;

    # the empty disk comes first in the boot order, so the ISO only boots until
    # the system is installed
    cdrom = lib.optional vm.iso.enable {
      datastore_id = datastoreId vm.iso.datastore;
      inherit (vm.iso) path;
    };
  } vm.settings;

  output.ip.value = "\${vsphere_virtual_machine.vm.default_ip_address}";
}
