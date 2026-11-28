# V2ray_base

Single-client Xray VLESS deployment assets.

## Oracle Cloud Always Free deployment (recommended)

The repository includes `oracle-free-user-data.sh`, a cloud-init bootstrap script for an Ubuntu VM. It installs Xray-core, generates a unique UUID and REALITY keypair on the VM, configures VLESS + REALITY using the current RAW transport on port 443, enables the host firewall, and writes the one client URI to:

`/root/origin-v2ray-client.txt`

### Before creating the VM

1. Use your existing Oracle Cloud account if you have one. Oracle permits only one Free Tier account per person; do not create extra accounts to obtain additional trial credits.
2. Sign up for Oracle Cloud Free Tier only if you do not already have an account. Oracle requires valid contact details, a phone number and a supported credit/debit card for identity verification. It may place a temporary authorization hold. Do not upgrade to Pay As You Go or create paid resources.
3. Choose your home region carefully because Always Free compute is provisioned in the tenancy's home region. Frankfurt is a sensible option when available.
4. Create an Ubuntu 24.04 x86_64 instance with shape `VM.Standard.E2.1.Micro`, marked **Always Free Eligible**. This shape includes 1 GB RAM, one public IPv4 on its VNIC and up to 50 Mbps internet bandwidth. Do not select paid shapes or additional paid disks.
5. Assign a public IPv4 and use a public subnet with an Internet Gateway and a default route to it.
6. In the VCN Security List or Network Security Group, allow inbound TCP 443 from `0.0.0.0/0`. Allow TCP 22 for SSH only from your own current public IP (/32) where possible. Do not open all UDP ports.
7. In the VM's Advanced Options / cloud-init user data field, paste the complete contents of `oracle-free-user-data.sh` before launching the instance.

### After the VM starts

Wait for cloud-init to finish. Connect by SSH with the key pair you selected at instance creation, then retrieve the profile:

```bash
sudo cat /root/origin-v2ray-client.txt
```

Import the resulting single `vless://` URI into v2rayNG using **Import config from clipboard**. Turn on VPN/TUN mode and Global routing for a full-device test. Check the visible public country at https://ipinfo.io.

### Important limitations

- The free E2.1.Micro shape is limited to 1/8 OCPU (with burst capability), 1 GB RAM and up to 50 Mbps internet bandwidth. This is a light-use single-user option, not a high-throughput production VPN.
- Oracle lists 10 TB/month of outbound data among Always Free resources, but that does not make the VM immune to idle-resource reclamation or service changes.
- Oracle may reclaim Always Free compute instances that meet its published idle criteria over a 7-day period. Keep expected use in mind.
- This script configures the Xray server and its client link, but it does not change MiniChat account country, GPS, or app-side region settings. MiniChat may use signals other than public IP.
- The VLESS/REALITY profile carries UDP proxy traffic over the selected TCP transport where supported by the client/core. Test video calling; do not assume every WebRTC app behaves identically.
- Do not share the client link. Anyone with it can use the proxy until you rotate the UUID/keys.
- Do not upgrade the tenancy or create non-Always-Free resources. Check Oracle's Limits, Quotas and Usage page before launching anything.

Official references:
- Oracle Free Tier FAQ: https://www.oracle.com/cloud/free/faq/
- Always Free resources: https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm
- Xray VLESS: https://xtls.github.io/en/config/inbounds/vless.html
- Xray REALITY: https://xtls.github.io/en/config/transports/reality.html
