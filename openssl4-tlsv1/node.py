# Builds an HTTPS node with default settings; no server is needed, the error is raised at construction.
import ssl, elastic_transport
from elastic_transport import NodeConfig, Urllib3HttpNode
print("elastic-transport", elastic_transport.__version__, "|", ssl.OPENSSL_VERSION)
Urllib3HttpNode(NodeConfig("https", "localhost", 9200))
print("default https node built ok")
cfg = NodeConfig("https", "localhost", 9200, ssl_version=ssl.TLSVersion.TLSv1_2)
Urllib3HttpNode(cfg)
print("ssl_version=TLSVersion.TLSv1_2 node built ok")
