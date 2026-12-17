# 14-boot-and-recovery: tester guide

Four PowerVC actions that need a lab set up for them, so they are run by hand
on a VM that already exists. Nothing is created or destroyed: each action
runs only when you invoke it.

| Test | What it does | Lab you need |
|---|---|---|
| A. Power on with a boot string | Powers a VM on with a one-time boot string | any VM you may restart |
| B. IBM i boot mode | Sets the IPL source and keylock of an IBM i VM | an IBM i VM |
| C. IBM i network boot | Boots an IBM i VM from an NFS image or iSCSI tape | an IBM i VM, plus an NFS server with an IBM i image or an iSCSI tape target the VM can reach |
| D. Evacuate | Restarts a VM on another host because its host is down | two hosts; one you can take down; the VM with simplified remote restart enabled |

## Before you start

```sh
cd examples/14-boot-and-recovery
source ../setup-env.sh          # PowerVC login (OS_* variables)
terraform init
terraform test -filter=tests/unit_plan.tftest.hcl   # offline checks, 9 should pass
```

Find the VM's UUID in the PowerVC UI (VM details) or with
`openstack server list`. Each command below passes it as `-var vm_id=...`.

To see what PowerVC reports for the VM at any time:

```sh
terraform apply -var vm_id=<uuid>      # reads the VM, changes nothing
```

The `vm` output shows `power_state`, `host`, `ipl_source`, `keylock_pos`,
`netboot` and `pending_bootstring`.

## A. Power on with a boot string

1. Shut the VM off (PowerVC UI, or the power_off action).
2. Run:
   ```sh
   terraform apply -var vm_id=<uuid> -var 'bootstring=<boot string>' \
     -invoke=action.openstack_compute_instance_v2_power_on.with_bootstring
   ```
3. Expected:
   * `Actions: 1 invoked`, and the VM is **ACTIVE**.
   * The LPAR activation used the boot string; check it in the HMC
     (activation / boot history) or on the console.
   * Re-run `terraform apply -var vm_id=<uuid>`: `pending_bootstring` is
     null. PowerVC removes the boot string once it has used it.
4. Negative: run step 2 on a **running** VM. Expected:
   `Error: Instance is already ACTIVE ... a bootstring is used only when the
   VM powers on; power it off first`. Nothing is sent to PowerVC.

Already checked on 192.168.1.100 (HMC, RHEL): steps 2 and 4 behave as above.
What still needs a lab is a boot string with a visible effect, for example
booting from a specific device.

## B. IBM i boot mode

1. Run:
   ```sh
   terraform apply -var vm_id=<ibmi-uuid> -var ipl_mode=d -var keylock_pos=manual \
     -invoke=action.openstack_compute_instance_v2_ibmi_boot_mode.set
   ```
2. Expected: `Actions: 1 invoked`; `ipl_source = "d"`,
   `keylock_pos = "manual"`. The HMC shows IPL source D and keylock manual
   for the LPAR.
3. Set it back: the same command with `-var ipl_mode=b -var keylock_pos=normal`.
4. Negative (stops at plan, nothing sent): `-var ipl_mode=d -var keylock_pos=normal`
   gives `PowerVC: ipl_mode d needs keylock_pos manual.`

## C. IBM i network boot

1. Shut the IBM i VM off.
2. Set the netboot settings. For NFS:
   ```sh
   terraform apply -var vm_id=<ibmi-uuid> \
     -var 'netboot_nfs={server_ip_address="<nfs-ip>", server_directory="<dir with the IBM i image>"}' \
     -invoke=action.openstack_compute_instance_v2_ibmi_netboot.set
   ```
   For iSCSI tape:
   ```sh
   terraform apply -var vm_id=<ibmi-uuid> \
     -var 'netboot_iscsi={target_ip_address="<ip>", target_name="<target iqn>", initiator_name="<vm iqn>", target_port="3260"}' \
     -invoke=action.openstack_compute_instance_v2_ibmi_netboot.set
   ```
3. Expected: `Actions: 1 invoked`; `netboot` shows the settings, and
   `ipl_source = "d"`, `keylock_pos = "manual"`.
4. Power on (`power_on` action or the PowerVC UI). Expected: the VM boots
   from the NFS image or the tape. Watch it on the console.
5. Remove the settings:
   ```sh
   terraform apply -var vm_id=<ibmi-uuid> -var remove_netboot=true \
     -invoke=action.openstack_compute_instance_v2_ibmi_netboot.set
   ```
   Expected: `netboot` is null, `ipl_source = "b"`, `keylock_pos = "normal"`.
6. Negative checks:
   * On a **non-IBM i** VM, step 2 fails with PowerVC's
     `Network boot mode is only support ibmi instances.` (already checked on
     192.168.1.100).
   * An empty setting, both NFS and iSCSI, or remove with settings: stops at
     plan with a message, nothing sent.

Please report: whether the boot in step 4 worked, and for iSCSI, whether a
target with CHAP needs anything more (PowerVC sizes the LPAR keystore for
CHAP at power-on).

## D. Evacuate

1. Make sure the VM has simplified remote restart enabled (VM details in
   PowerVC, or example 13's `srr_capability = true`), and that another host
   in the same host group is up.
2. Take the VM's host down (power it off, or disconnect it from the HMC)
   until PowerVC shows the host as `error`, `power off` or `no connection`.
3. Run (leave out `evacuate_host` to let PowerVC pick):
   ```sh
   terraform apply -var vm_id=<uuid> -var evacuate_host=<target host> \
     -invoke=action.openstack_compute_instance_v2_evacuate.restart
   ```
4. Expected: `Actions: 1 invoked`; the `vm` output shows the new `host`, and
   the VM is running there.
5. Negative: run step 3 while the host is **up**. Expected: the action
   stops with the reason (evacuate is only for a down host; use live
   migration) and sends nothing.

## What to send back

For each test: the command, the `Actions: 1 invoked` line or the full
`Error:` block, and the `vm` output afterwards. Leave out passwords and
`OS_*` values.
