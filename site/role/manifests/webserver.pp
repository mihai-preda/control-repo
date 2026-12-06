# role webserver
class role::webserver {
  include profile::certificates
  include profile::puppetboard
  include profile::app_proxy
  include profile::kvm_proxy
  include profile::resolver
  include accounts
  include firewalld
  include profile::base
  include profile::openvox_agent
  include epel
  include profile::zabbix_agent
}
