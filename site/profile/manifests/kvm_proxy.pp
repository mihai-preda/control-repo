# TLS reverse proxy fronting the GL.iNet Comet KVM with this host's Let's
# Encrypt certificate. A firmware update wipes the KVM's root overlay, which
# took a certbot install and custom cert on the device with it; terminating
# TLS here means the KVM can keep its factory self-signed cert and firmware
# updates no longer matter.
#
# Its own vhost on its own port for the same reason as profile::app_proxy:
# puppetboard's WSGIScriptAlias claims '/' on the :443 vhost.
#
# The KVM UI is driven over WebSockets (kvmd's /api/ws, janus's /janus/ws),
# so the ProxyPass carries upgrade=websocket. WebRTC media is not proxied:
# janus negotiates it directly between the browser and the KVM.
#
# @param backend_url the KVM's own HTTPS endpoint, including trailing slash
# @param port the TLS port this vhost listens on
# @param servername vhost name; must match a SAN on this host's LE cert
class profile::kvm_proxy (
  Stdlib::HTTPSUrl $backend_url,
  Stdlib::Port     $port       = 8444,
  String[1]        $servername = $facts['networking']['fqdn'],
) {
  include profile::certificates

  $le_dir = "/etc/letsencrypt/live/${facts['networking']['fqdn']}"

  # httpd may only bind ports labelled http_port_t under SELinux.
  selinux::port { "kvm-proxy-${port}":
    ensure   => present,
    seltype  => 'http_port_t',
    protocol => 'tcp',
    port     => $port,
    before   => Apache::Vhost["${servername}-kvm-proxy"],
  }

  apache::vhost { "${servername}-kvm-proxy":
    servername                => $servername,
    port                      => $port,
    docroot                   => '/var/www/html',
    manage_docroot            => false,
    ssl                       => true,
    ssl_cert                  => "${le_dir}/cert.pem",
    ssl_key                   => "${le_dir}/privkey.pem",
    ssl_chain                 => "${le_dir}/chain.pem",
    # The KVM's factory cert is self-signed with CN=localhost and is
    # regenerated on firmware updates, so neither its chain nor its name can
    # be verified or pinned. The proxy->KVM hop stays encrypted, but is not
    # authenticated: it relies on the 10.21.2.0/24 leg being trusted.
    ssl_proxyengine           => true,
    ssl_proxy_verify          => 'none',
    ssl_proxy_check_peer_name => 'off',
    ssl_proxy_check_peer_cn   => 'off',
    proxy_pass                => [
      {
        'path'         => '/',
        'url'          => $backend_url,
        'reverse_urls' => [$backend_url],
        'params'       => { 'upgrade' => 'websocket' },
      },
    ],
    require                   => Class['profile::certificates'],
  }
}
