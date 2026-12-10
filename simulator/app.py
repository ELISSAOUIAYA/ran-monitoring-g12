import math, os, random, time
from prometheus_client import start_http_server, Gauge, Counter

COMPONENT = os.getenv("COMPONENT", "o-du")   # o-ru | o-du | o-cu
CELL = os.getenv("CELL", "cell-1")

# Chaque cellule a sa propre phase -> charges differentes, mais tous les pods
# d'une meme cellule partagent la meme charge (calculee a partir de l'heure).
PHASE = {"cell-1": 0.0, "cell-2": 2.1}.get(CELL, 0.0)

def load():
    """Charge de la cellule entre 0 et 1 (cycle de 10 min pour la demo)."""
    base = 0.55 + 0.35 * math.sin(2 * math.pi * time.time() / 600 + PHASE)
    return min(1.0, max(0.05, base + random.gauss(0, 0.03)))

if COMPONENT == "o-ru":
    rsrp = Gauge("ran_ru_rsrp_dbm", "RSRP (dBm)")
    sinr = Gauge("ran_ru_sinr_db", "SINR (dB)")
    def step(l):
        sinr.set(26 - 14 * l + random.gauss(0, 1))          # plus de charge = plus d'interference
        rsrp.set(-80 - 15 * l + random.gauss(0, 2))

elif COMPONENT == "o-du":
    prb = Gauge("ran_du_prb_utilization", "PRB utilization %")
    lat = Gauge("ran_du_latency_ms", "Latency ms")
    bler = Gauge("ran_du_bler_percent", "BLER %")
    def step(l):
        prb.set(min(100, 100 * l * 0.95 + random.gauss(0, 2)))
        lat.set(5 + 35 * l ** 3 + random.gauss(0, 1))        # explose en cas de forte charge
        bler.set(max(0, 1 + 12 * max(0, l - 0.6) + random.gauss(0, 0.3)))

elif COMPONENT == "o-cu":
    ues = Gauge("ran_cu_connected_ues", "Connected UEs")
    dl = Gauge("ran_cu_throughput_dl_mbps", "DL throughput Mbps")
    ul = Gauge("ran_cu_throughput_ul_mbps", "UL throughput Mbps")
    ho = Counter("ran_cu_handovers_total", "Handovers")
    fail = Counter("ran_cu_attach_failures_total", "Attach failures")
    def step(l):
        n = int(40 + 160 * l)
        ues.set(n)
        dl.set(n * random.uniform(3.5, 4.5) * (1.1 - 0.4 * l))
        ul.set(n * random.uniform(0.6, 0.9) * (1.1 - 0.4 * l))
        ho.inc(random.randint(0, max(1, n // 40)))
        if l > 0.8 and random.random() < 0.7:               # echecs d'attachement si cellule saturee
            fail.inc(random.randint(1, 3))
else:
    raise SystemExit(f"COMPONENT inconnu: {COMPONENT}")

start_http_server(8000)
while True:
    step(load())
    time.sleep(2)
