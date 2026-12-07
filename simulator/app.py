import random, time
from prometheus_client import start_http_server, Gauge

ues = Gauge('ran_connected_ues', 'Connected UEs')
thr = Gauge('ran_throughput_mbps', 'Throughput Mbps')
lat = Gauge('ran_latency_ms', 'Latency ms')
prb = Gauge('ran_prb_utilization', 'PRB utilization %')

start_http_server(8000)
while True:
    ues.set(random.randint(50, 200))
    thr.set(random.uniform(100, 900))
    lat.set(random.uniform(5, 40))
    prb.set(random.uniform(20, 90))
    time.sleep(2)
