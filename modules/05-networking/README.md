# Module 5: Networking (give a service an address and a name, then troubleshoot it)

## Scenario
The orders service from Module 3 works on srv1, but staff on other machines should reach it as `orders.lab.internal`, not by guessing IPs. You will give the service its own IP, run a small company DNS server that answers for `lab.internal`, point the client at it, and then learn the layered method for troubleshooting "I can't reach it". You already know networks from CCNA; this module shows the Linux side of the same ideas.

## Concept
- **Linux network tools (modern `iproute2`):** `ip addr` (addresses), `ip route` (routing table), `ip neigh` (ARP table), `ss` (sockets/ports). They replace the older `ifconfig`, `route`, `netstat`.
- **netplan** is Ubuntu's persistent network config (YAML in `/etc/netplan/`, applied with `netplan apply`). Anything you set only with `ip addr add` disappears at reboot.
- **DNS on Linux:** `systemd-resolved` is the local resolver. You can send only certain domains to a specific DNS server (split DNS), exactly what companies do for internal names. `dnsmasq` is a small DNS/DHCP server.
- **Troubleshoot bottom-up** (like the OSI model): link up? IP correct? route/gateway? DNS? port listening? firewall? app answering? Test one layer at a time.

## Do it
srv1 is the server (`vagrant ssh srv1`), cl1 the client (`vagrant ssh cl1`). Commands are scripted in `solution.sh` (srv1) and `solution-client.sh` (cl1). Module 3 must be done (the service must be running).

**On srv1**
```bash
ip -br addr                          # interfaces; eth0 = NAT to the internet, eth1 = the lab network
ip route                             # default route and connected networks
ss -ltnp                             # listening TCP ports and which process owns them (find :8080)
sudo apt-get install -y dnsmasq dnsutils tcpdump
sudo nano /etc/netplan/60-service-ip.yaml    # add a second IP: 192.168.56.111/24 on eth1 (see solution.sh for the file)
sudo chmod 600 /etc/netplan/60-service-ip.yaml
sudo netplan apply                   # apply; "netplan try" is the safe version that rolls back if you lose access
ip -br addr show eth1                # both .11 and .111 are there
sudo nano /etc/dnsmasq.d/lab.conf    # DNS records for lab.internal (see solution.sh)
sudo systemctl restart dnsmasq
dig @192.168.56.11 orders.lab.internal +short    # ask OUR dns server directly: expect 192.168.56.111
```

**On cl1**
```bash
sudo nano /etc/systemd/resolved.conf.d/lab.conf   # DNS=192.168.56.11 and Domains=~lab.internal (see solution-client.sh)
sudo systemctl restart systemd-resolved
resolvectl status | grep -A3 eth1                 # the lab DNS server is now configured
getent hosts orders.lab.internal                  # resolves the name the same way applications do
curl http://orders.lab.internal:8080/health       # the end-to-end test
```

**Watch the traffic.** On srv1 run `sudo tcpdump -ni eth1 port 8080 or port 53`, then repeat the curl on cl1. You will see the DNS query, the TCP three-way handshake (SYN, SYN-ACK, ACK) and the HTTP request, the same packets you studied for CCNA, now captured live.

## Break it / fix it (work bottom-up)
1. **Service down:** `sudo systemctl stop orders-api`; from cl1 `curl http://orders.lab.internal:8080/health` gives "Connection refused" (host reachable, nothing listening). Compare with step 2. Restart the service.
2. **DNS down:** `sudo systemctl stop dnsmasq`; cl1 `curl` now says "Could not resolve host", while `curl http://192.168.56.111:8080/health` still works. Same symptom for users ("can't open the site"), different layer. Restart dnsmasq.
3. **Wrong IP:** on srv1 `sudo ip addr del 192.168.56.111/24 dev eth1`; cl1 curl hangs (timeout) rather than refusing. Learn the three failure signatures: *refused* = reachable, no listener; *timeout* = no path or firewall drop; *could not resolve* = DNS. Restore with `sudo netplan apply`.

## Verify
```bash
# on srv1:
sudo bash /vagrant/modules/05-networking/verify.sh
# on cl1:
sudo bash /vagrant/modules/05-networking/verify-client.sh
```
Note: Ubuntu may print "Permissions ... too open" netplan warnings for files shipped by the Vagrant box. They are harmless here; on a real server you would `chmod 600` them.

## Check yourself
1. What is the difference between "connection refused" and a timeout, and what does each suggest?
2. Why does `ip addr add` not survive a reboot but a netplan file does?
3. What does `Domains=~lab.internal` do on the client?
4. Which command shows which process is listening on port 8080?
5. In the tcpdump capture, which packets form the TCP handshake?

## Your turn
1. Add a DNS record `db1.lab.internal` pointing at 192.168.56.12 and prove cl1 resolves it.
2. On cl1, add a static route for a made-up network (`ip route add 10.99.0.0/24 via 192.168.56.11`), confirm with `ip route get 10.99.0.5`, then remove it.
