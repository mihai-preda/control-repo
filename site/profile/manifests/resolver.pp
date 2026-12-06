# resolver profile
# @param nameserver1 = local dns server
# @param nameserver2 = public dns server, usually quad9 or cloudflare's quad 1
# @param domain = local domain name
# @param search = domain to search
# @param manage_networkmanager = tell NetworkManager to leave /etc/resolv.conf
#   alone. Without this NM rewrites the file from DHCP on every lease renewal
#   and Puppet puts it back on the next run, so the two keep undoing each other.
class profile::resolver (
  String  $nameserver1           = '10.21.2.254',
  String  $nameserver2           = '9.9.9.9',
  String  $domain                = 'preda.ca',
  String  $search                = 'preda.ca',
  Boolean $manage_networkmanager = true,
) {
  $str = "search ${search}
domain ${domain}
nameserver ${nameserver1}
nameserver ${nameserver2}
"

  if $manage_networkmanager {
    file { '/etc/NetworkManager/conf.d/90-puppet-dns-none.conf':
      ensure  => file,
      owner   => 'root',
      group   => 'root',
      mode    => '0644',
      content => "# Managed by Puppet (profile::resolver): /etc/resolv.conf is Puppet's.\n[main]\ndns=none\n",
      notify  => Exec['networkmanager-reload-conf'],
    }

    # Re-reads NetworkManager.conf without touching connections.
    exec { 'networkmanager-reload-conf':
      command     => '/usr/bin/nmcli general reload conf',
      refreshonly => true,
      before      => File['/etc/resolv.conf'],
    }
  }

  file { '/etc/resolv.conf':
    ensure  => file,
    content => $str,
  }
}
