# Makes the test captures from real frames (needs python3-scapy + tcpdump):
#   python3 make-fixtures.py lldp.pcap cdp.pcap arp.pcap
#   for f in lldp cdp; do tcpdump -nn -v -e -r $f.pcap > $f.txt; done; tcpdump -n -e -r arp.pcap > arp.txt
import sys
from scapy.all import Ether, wrpcap, Raw
from scapy.contrib.lldp import (LLDPDUChassisID, LLDPDUPortID, LLDPDUTimeToLive,
    LLDPDUSystemName, LLDPDUPortDescription, LLDPDUEndOfLLDPDU, LLDPDUManagementAddress)
from scapy.contrib.cdp import CDPv2_HDR, CDPMsgDeviceID, CDPMsgPortID, CDPMsgAddr, CDPAddrRecordIPv4, CDPMsgPlatform
from scapy.layers.l2 import LLC, SNAP
lldp = Ether(dst="01:80:c2:00:00:0e", src="00:1b:1b:aa:bb:cc", type=0x88cc) / \
    LLDPDUChassisID(subtype=4, id="00:1b:1b:aa:bb:cc") / LLDPDUPortID(subtype=5, id="X1 P2") / \
    LLDPDUTimeToLive(ttl=120) / LLDPDUPortDescription(description="Siemens, SIMATIC NET, Ext. port 2") / \
    LLDPDUSystemName(system_name="scalance-ug") / LLDPDUManagementAddress(management_address_subtype=1, management_address=bytes([192,168,0,2]), interface_numbering_subtype=2, interface_number=1) / LLDPDUEndOfLLDPDU()
cdp = Ether(dst="01:00:0c:cc:cc:cc", src="00:0c:29:11:22:33") / LLC() / SNAP() / CDPv2_HDR(vers=2, ttl=180, msg=[
    CDPMsgDeviceID(val=b"core-sw01"), CDPMsgAddr(addr=[CDPAddrRecordIPv4(addr="10.0.0.1")]),
    CDPMsgPortID(iface=b"GigabitEthernet1/0/12"), CDPMsgPlatform(val=b"cisco WS-C2960X")])
wrpcap(sys.argv[1], [lldp]); wrpcap(sys.argv[2], [cdp])

# ARP: a normal request, a reply, and a probe from a device that checks if its IP is free (tell 0.0.0.0)
from scapy.all import ARP
arp = [Ether(src="00:1b:1b:11:22:33", dst="ff:ff:ff:ff:ff:ff") / ARP(op=1, hwsrc="00:1b:1b:11:22:33", psrc="192.168.0.10", pdst="192.168.0.1"),
       Ether(src="fa:ed:a9:18:fc:88", dst="00:1b:1b:11:22:33") / ARP(op=2, hwsrc="fa:ed:a9:18:fc:88", psrc="192.168.0.1", hwdst="00:1b:1b:11:22:33", pdst="192.168.0.10"),
       Ether(src="00:0e:8c:aa:bb:cc", dst="ff:ff:ff:ff:ff:ff") / ARP(op=1, hwsrc="00:0e:8c:aa:bb:cc", psrc="0.0.0.0", pdst="192.168.1.50")]
wrpcap(sys.argv[3], arp)
