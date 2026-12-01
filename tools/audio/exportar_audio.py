"""Exporta al juego el audio elegido (docs/AUDIO.md): sonidos a assets/audio/sfx y música a assets/audio/musica.

La síntesis está en tools/audio/bocetos (sonidos.py y musica_suave.py). La música pasa por Godot, que la guarda
comprimida (QOA) con el bucle exacto, y al final se corre la importación.
Uso: py -3.13 tools/audio/exportar_audio.py [ruta a la consola de Godot]
"""
import glob
import os
import shutil
import subprocess
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE / "bocetos"))

import musica_suave as U  # noqa: E402
import sonidos as F  # noqa: E402
import synth as S  # noqa: E402

SFX = ROOT / "assets" / "audio" / "sfx"
MUSIC_SOURCE = ROOT / "test-results" / "audio-musica"
TAIL = 16  # ver guardar_musica.gd

# nombre en el juego -> archivo que genera sonidos.py
NAMES = {
    **{f"mezclar_{v}": f"S1_{v}" for v in range(3)},
    **{f"tirar_{v}": f"T3_{v}" for v in range(3)},
    **{f"mesa_{v}": f"M1_{v}" for v in range(5)},
    **{f"vaso_{v}": f"A_cup{v}" for v in range(2)},
    "anotar": "A_score", "anotar_grande": "A_big", "agrupar": "A_agrupar", "comprar": "A_comprar",
    "reparar": "A_reparar", "resquebrajar": "A_romper", "nivel": "A_nivel",
}


def export_sounds():
    F.main()
    SFX.mkdir(parents=True, exist_ok=True)
    for name, source in NAMES.items():
        shutil.copyfile(F.OUT / "sfx" / f"{source}.wav", SFX / f"{name}.wav")
    # El vendedor habla de a una sílaba por vez: las cinco de la frase elegida, sueltas.
    rng = S.rng_for("A", "vendedor")
    for k, f in enumerate([300, 255, 335, 280, 230]):
        x = F.buf(0.2)
        S.mix_into(x, S.modal(S.samples(.09), [(f, .022, 1.0), (f * 2.7, .009, .45)], rng, .04, .003), 0.0, .8)
        S.write_wav(SFX / f"vendedor_{k}.wav", F.level(S.room(x, "A-vendedor", wet=0.09, decay=0.08, seconds=0.35), "vendedor"))


def export_music():
    MUSIC_SOURCE.mkdir(parents=True, exist_ok=True)
    (MUSIC_SOURCE.parent / "audio-musica" / ".gdignore").touch()
    for level in U.C_LEVELS:  # la opción C, «Trío de salón»
        mix, _ = U.master("C", level)
        name = "semilla" if level["id"] == "8" else f"nivel_{level['id']}"
        S.write_wav(MUSIC_SOURCE / f"{name}.wav", np.concatenate([mix, mix[:, :TAIL]], axis=1))
        print(name, f"{mix.shape[1] / S.SR:.2f} s", flush=True)


def godot_console():
    if len(sys.argv) > 1:
        return sys.argv[1]
    found = glob.glob(os.path.join(os.path.expanduser("~"), "Desktop", "Godot*_console.exe"))
    if not found:
        sys.exit("No se encontró la consola de Godot: pasá su ruta como argumento.")
    return found[0]


def main():
    godot = godot_console()
    export_sounds()
    export_music()
    subprocess.run([godot, "--headless", "--path", str(ROOT), "--script", "res://tools/audio/guardar_musica.gd"], check=True)
    subprocess.run([godot, "--headless", "--path", str(ROOT), "--import"], check=True)


if __name__ == "__main__":
    main()
