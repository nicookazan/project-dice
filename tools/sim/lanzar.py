"""Lanza la simulación de balance en paralelo (un proceso de Godot por tanda de semillas).

Uso:  py -3.13 tools/sim/lanzar.py --version base --plan azar=300,novato=600,competente=600 [--workers 11] [--tanda 20]
Escribe test-results/sim/<version>/<perfil>-<desde>.jsonl. Reanudable: salta las tandas que ya existen completas.
"""
import argparse, glob, os, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def godot_consola():
    candidatos = glob.glob(os.path.join(os.path.expanduser("~"), "Desktop", "Godot*_console.exe"))
    if not candidatos:
        sys.exit("No encontré la versión de consola de Godot en el Escritorio.")
    return sorted(candidatos)[-1]


def tanda(godot, version, perfil, desde, cantidad, copa, desbloqueo, objetivos="", recompensa="1", jefes=""):
    carpeta = os.path.join(RAIZ, "test-results", "sim", version)
    os.makedirs(carpeta, exist_ok=True)
    sufijo = "" if copa == "classic" and desbloqueo == "none" else f"-{copa}-{desbloqueo}"
    salida = os.path.join(carpeta, f"{perfil}{sufijo}-{desde}.jsonl")
    if os.path.exists(salida):
        with open(salida, encoding="utf-8") as f:
            if sum(1 for _ in f) >= cantidad:
                return perfil, desde, "omitida"
    orden = [godot, "--headless", "--path", RAIZ, "--script", "res://tools/sim/run_sim.gd", "--",
             f"--profile={perfil}", f"--from={desde}", f"--count={cantidad}", f"--out={salida}",
             f"--cup={copa}", f"--unlock={desbloqueo}", f"--version={version}", f"--targets={objetivos}", f"--reward={recompensa}", f"--bosses={jefes}"]
    inicio = time.time()
    r = subprocess.run(orden, cwd=RAIZ, capture_output=True, text=True)
    return perfil, desde, f"{time.time() - inicio:.0f} s" if r.returncode == 0 else f"ERROR {r.returncode}: {r.stderr[-300:]}"


def mantener_despierta():
    """Pide a Windows que no suspenda la compu ni apague la pantalla por inactividad mientras corre el proceso (se libera al terminar)."""
    if os.name != "nt":
        return
    import ctypes
    ES_CONTINUOUS, ES_SYSTEM_REQUIRED = 0x80000000, 0x00000001
    ctypes.windll.kernel32.SetThreadExecutionState(ES_CONTINUOUS | ES_SYSTEM_REQUIRED)


def main():
    mantener_despierta()
    p = argparse.ArgumentParser()
    p.add_argument("--version", default="base")
    p.add_argument("--plan", required=True, help="perfil=cantidad,perfil=cantidad")
    p.add_argument("--workers", type=int, default=11)
    p.add_argument("--tanda", type=int, default=20)
    p.add_argument("--cup", default="classic")
    p.add_argument("--unlock", default="none")
    p.add_argument("--targets", default="", help="multiplicadores de objetivo por nivel, ej. 1,1,1.5,1.9,2.2,2.1,1.9")
    p.add_argument("--bosses", default="", help="multiplicadores solo de los jefes por nivel")
    p.add_argument("--reward", default="1", help="multiplicador de la recompensa base")
    a = p.parse_args()
    godot = godot_consola()
    trabajos = []
    for item in a.plan.split(","):
        perfil, cantidad = item.split("=")
        cantidad = int(cantidad)
        for desde in range(0, cantidad, a.tanda):
            trabajos.append((perfil, desde, min(a.tanda, cantidad - desde)))
    # Los perfiles más lentos primero: reparten mejor el tiempo entre procesos.
    peso = {"optimizador": 0, "especialista": 1, "competente": 1, "novato": 2, "azar": 3}
    trabajos.sort(key=lambda t: (peso.get(t[0], 5), t[1]))
    inicio = time.time()
    hechos = 0
    with ThreadPoolExecutor(max_workers=a.workers) as pool:
        futuros = [pool.submit(tanda, godot, a.version, perfil, desde, cant, a.cup, a.unlock, a.targets, a.reward, a.bosses) for perfil, desde, cant in trabajos]
        for futuro in futuros:
            perfil, desde, estado = futuro.result()
            hechos += 1
            if estado.startswith("ERROR"):
                print(f"[{hechos}/{len(futuros)}] {perfil} {desde}: {estado}", flush=True)
            elif hechos % 5 == 0 or hechos == len(futuros):
                print(f"[{hechos}/{len(futuros)}] listo ({time.time() - inicio:.0f} s)", flush=True)
    if os.name == "nt":
        import ctypes
        ctypes.windll.kernel32.SetThreadExecutionState(0x80000000)
    print(f"Terminó en {time.time() - inicio:.0f} s")


if __name__ == "__main__":
    main()
