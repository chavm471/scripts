#!/bin/sh

#The following features are added:
# switching (internal to the network) via FreeBSD pf
# DHCP (Dynamic Host Configure Protocol), DNS (Domain Name Server) via dnsmasq
# firewall via FreeBSD pf
# NAT layer via FreeBSD pf

# Set your network interfaces names; set these as they appear in ifconfig
# they will not be renamed during the course of installation
WAN="eth0"
LAN="em1"

# Install dnsmasq
# -y: Automatically confirms all prompts
sudo pkg install -y dnsmasq shfmt groff eza zsh vim emacs git groff gdb bat figlet filters cowsay lolcat fontforge doxygen gawk hexyl sipcalc direnv wireshark tcpdump ruby ruby33-gems pyenv atuin fastfetch sunwait diff-so-fancy btop autojump fzf cmake sudo curl suricata

if [ $? -ne 0]; then
	echo "Failed to install packages"
	exit 1
fi

sudo gem install colorls mdless

if [ $? -ne 0 ]; then
	echo "Failed to install gems"
	exit 1
fi

#enable forwarding
sudo sysrc gateway_enable="YES"
#Enable immediately
sudo sysctl net.inet.ip.forwarding=1

#Set LAN IP
sudo ifconfig ${LAN} inet 192.168.33.1 netmask 255.255.255.0
#Make IP setting persistent
sudo sysrc "ifconfig_${LAN}=inet 192.168.33.1 netmask 255.255.255.0"

sudo ifconfig ${LAN} up
sudo ifconfig ${LAN} promisc

#Enable dnsmasq on boot
sudo sysrc dnsmasq_enable="YES"

#Edit dnsmasq configuration
echo "interface=${LAN}" | sudo tee -a /usr/local/etc/dnsmasq.conf
echo "dhcp-range=192.168.33.50,192.168.33.150,12h" | sudo tee -a /usr/local/etc/dnsmasq.conf
echo "dhcp-option=option:router,192.168.33.1" | sudo tee -a /usr/local/etc/dnsmasq.conf


#sed (stream editor) to modify /etc/ssh/sshd_config
# -i edit file in-place (modify the file directly
#'s/old/new/', s = substitution,
#	#Port 22 is the pattern to find
#	Port 2222 is the replacement
sudo sed -i '' 's/#Port 22/Port 2222/' /etc/ssh/sshd_config

sudo service sshd restart

# tee ran with sudo has permission to write the file.
# If you do 
# sudo echo "text" > /etc/pf.conf	then sudo applies to echo not 
# redirect. Thus it wont have permission to write to file.

#Configure PF for NAT
echo "
ext_if=\"${WAN}\"
int_if=\"${LAN}\"

icmp_types = \"{ echoreq, unreach }\"
services = \"{ ssh, domain, http, ntp, https }\"
server = \"192.168.33.63\"
ssh_rdr = \"2222\"
table <rfc6890> { 0.0.0.0/8 10.0.0.0/8 100.64.0.0/10 127.0.0.0/8 169.254.0.0/16          \\
                  172.16.0.0/12 192.0.0.0/24 192.0.0.0/29 192.0.2.0/24 192.88.99.0/24    \\
                  192.168.0.0/16 198.18.0.0/15 198.51.100.0/24 203.0.113.0/24            \\
                  240.0.0.0/4 255.255.255.255/32 }
table <bruteforce> persist

#options
set skip on lo0

#normalization
scrub in all fragment reassemble max-mss 1440

#NAT rules
nat on \$ext_if from \$int_if:network to any -> (\$ext_if)
rdr pass log on $ext_if inet proto tcp from any to port 22 -> $server port 22

#blocking rules
antispoof quick for \$ext_if
block in quick log on egress from <rfc6890>
block return out quick log on egress to <rfc6890>
block log all

#pass rules
pass in quick on \$int_if inet proto udp from any port = bootpc to 255.255.255.255 port = bootps keep state label \"allow access to DHCP server\"
pass in quick on \$int_if inet proto udp from any port = bootpc to \$int_if:network port = bootps keep state label \"allow access to DHCP server\"
pass out quick on \$int_if inet proto udp from \$int_if:0 port = bootps to any port = bootpc keep state label \"allow access to DHCP server\"

pass in quick on \$ext_if inet proto udp from any port = bootps to \$ext_if:0 port = bootpc keep state label \"allow access to DHCP client\"
pass out quick on \$ext_if inet proto udp from \$ext_if:0 port = bootpc to any port = bootps keep state label \"allow access to DHCP client\"

pass in on \$ext_if proto tcp to port { ssh, 2222 } keep state (max-src-conn 15, max-src-conn-rate 3/1, overload <bruteforce> flush global)
pass out on \$ext_if proto { tcp, udp } to port \$services
pass out on \$ext_if inet proto icmp icmp-type \$icmp_types
pass in on \$int_if from \$int_if:network to any
pass out on \$int_if from \$int_if:network to any

pass out log on $int_if proto tcp from any to $server port { ssh }
" | sudo tee /etc/pf.conf

# Start dnsmasq
sudo service dnsmasq start

# Enable PF on boot
sudo sysrc pf_enable="YES"
sudo sysrc pflog_enable="YES"

# Start PF
sudo service pf start

# Load PF rules
sudo pfctl -f /etc/pf.conf

# Changes PermitRootLogin yes
sudo sed -i '' 's/#PermitRootLogin no/PermitRootLogin yes/g' /etc/ssh/sshd_config
sudo service sshd restart

# Configure /etc/rc.conf for suricata
echo "
suricata_enable="YES"
suricata_netamp="YES"
" | tee -a /etc/rc.conf

#Update suricata and enable the latest
sudo suricata-update
sudo suricata-update enable-source et/open
sudo suricata-update enable-source ptrules/open
sudo suricata update

sudo touch /var/lib/suricata/rules/custom.rules
cat <<EOF >> /var/lib/suricata/rules/custom.rules

drop smb any any -> any any (msg: "ATTACK [PTsecurity] CoronaBlue/SMBGhost DOS/RCE Attempt (CVE-2020-0796)"; flow: established; stream_size: both, <, 1000; content: "|FC|SMB"; depth: 8; byte_test: 4, >, 0x800134, 8, relative, little; reference: url, www.mcafee.com/blogs/other-blogs/mcafee-labs/smbghost-analysis-of-cve-2020-0796; reference: cve, 2020-0796; reference: url, rules.ptsecurity.com; classtype: attempted-admin; sid: 10005777; rev: 6;)
drop smb any any -> any any (msg: "ATTACK [PTsecurity] CoronaBlue/SMBGhost DOS/RCE Attempt (CVE-2020-0796)"; flow: established; content: "|FC|SMB"; depth: 8; byte_test: 4, >, 0x800134, 0, relative, little; reference: url, www.mcafee.com/blogs/other-blogs/mcafee-labs/smbghost-analysis-of-cve-2020-0796; reference: cve, 2020-0796; reference: url, rules.ptsecurity.com; classtype: attempted-admin; sid: 10005778; rev: 5;)
EOF

#Configure suricata.yaml file
cat <<EOF > /tmp/netmap.yaml
 - interface: eth0
   copy-mode: ips
   copy-iface: eth0^
 - interface: eth0^
   copy-mode: ips
   copy-iface: eth0
EOF

sudo sed -i '' ' /^netmap:/r /tmp/netmap.yaml' /usr/local/etc/suricata/suricata.yaml

sudo sed -i '' '/- suricata.rules / a\
- custom.rules
' /usr/local/etc/suricata/suricata.yaml

hostname | xargs echo -n > ethers.txt
echo -n ',' >> ethers.txt
ifconfig "$WAN" | awk -v wan="$WAN" '/ether/ {print wan" ← "$2}' | xargs echo -n >> ethers.txt
echo -n ',' >> ethers.txt
ifconfig "$LAN" | awk -v lan="$LAN" '/ether/ {print lan" → "$2}' >> ethers.txt

pyenv install 3.12.6
pyenv global 3.12.6

eval "$(pyenv init -)"

pip install --upgrade pip requests python-dateutil

#Checks if the file antigen.zsh DOES NOT EXIST in home directory
if [ ! -e $HOME/antigen.zsh ] ; then
	#Downloads the anitgen script and saves it as antigen.zsh
	curl -L git.io/antigen > $HOME/antigen.zsh
fi

#Checks if the TPM plugin directory DOES NOT EXIST in home directory
if [ ! -d $HOME/.tmux/plugins/tpm ]; then
	# Creates the necessary directory path
	mkdir -p $HOME/.tmux/plugins/tpm
	git clone https://github.com/tmux-plugins/tpm $HOME/.tmux/plugins/tpm
fi

#Checks if the .oh-my-zsh directry DOES NOT EXIST in home directory
if [ ! -d $HOME/.oh-my-zsh ]; then
	# Clones dirctory into path
	git clone https://github.com/ohmyzsh/ohmyzsh.git $HOME/.oh-my-zsh
fi

# Checks if the astral directory DOES NOT EXIST in home directory
if [ ! -d $HOME/clones/astral ]; then
	git clone https://github.com/sffjunkie/astral.git $HOME/clones/astral
fi

# Checks if the file or directory DOES NOT EXIST in home directory
if [ ! -e $HOME/.zshrc.local ]; then
	curl http://web.cecs.pdx.edu/~dmcgrath/setup_freebsd.tar.bz2 | tar xjvf - -C ~/
fi

# set the default shell to zsh
sudo chsh -s /usr/local/bin/zsh $LOGNAME

###############=====================################
###############= git configuration =################
git config unset --global user.name
#fill in and uncomment the next two lines!
git config --global user.name "Marcos Chavez Lopez"
git config --global user.email "mchav2@pdx.edu"
git config get --global user.name > /dev/null
if [ $? -ne 0 ]; then
	echo "Please set your git user.name and user.email!"
	echo "You were prompted to do this, but you didn't!"
    echo "git config --global user.name \"Your Name Here\""
    echo "git config --global user.email \"ODIN@pdx.edu\""
    echo "DO NOT RUN THIS SCRIPT AGAIN UNLESS YOU UNDERSTAND THE CONSEQUENCES!"
fi

git config --global core.pager "diff-so-fancy | less --tabs=4 -RFX"
git config --global interactive.diffFilter "diff-so-fancy --patch"
git config --global color.ui true
git config --global color.diff-highlight.oldNormal	"red bold"
git config --global color.diff-highlight.oldHighlight	"red bold 52"
git config --global color.diff-highlight.newNormal	"green bold"
git config --global color.diff-highlight.newHighlight	"green bold 22"
git config --global color.diff.meta		"11"
git config --global color.diff.frag		"magenta bold"
git config --global color.diff.func		"146 bold"
git config --global color.diff.commit	"yellow bold"
git config --global color.diff.old		"red bold"
git config --global color.diff.new		"green bold"
git config --global color.diff.whitespace "red reverse"

echo " cd .antigen/bundles/romkatv/powerlevel10k/gitstatus"
echo " ./build -s -w"
