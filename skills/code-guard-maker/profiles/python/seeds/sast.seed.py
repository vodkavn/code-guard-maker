import subprocess


def sast_seed(command: str) -> None:
    subprocess.run(command, shell=True)
