# colab-runtime

Use Google Colab's notebook interface while the code runs on **your own machine**, with its
NVIDIA GPU (or its CPU) and its files.

```
your browser (Colab)  ──▶  http://127.0.0.1:9000  ──▶  Docker container on your machine  ──▶  GPU / CPU
```

It runs Google's official Colab runtime image in Docker, so notebooks see the same environment as
on Colab, and connects to it through Colab's **Connect to a local runtime**.

## Features

- **One command:** `./start-colab.sh` starts the runtime and prints the URL to paste into Colab
- **GPU when there is one:** uses an NVIDIA GPU if the machine has a usable one, otherwise runs on the CPU
- **Your files in Colab:** `~/colab-content` on your machine appears at `/content/myfiles`
- **Private by default:** listens on `127.0.0.1` only; other machines reach it through an SSH tunnel
- **Survives reboots:** the runtime starts again by itself; run `./start-colab.sh` for the new URL

## Requirements

- Linux on an x86-64 (Intel or AMD) processor, with Docker. Google publishes the image for x86-64
  only, so Apple Silicon Macs can't run it at a usable speed (they can still be the machine you
  open Colab on).
- For the GPU: an NVIDIA card, its driver, and the NVIDIA Container Toolkit. Other GPUs aren't used.
- A Google account, to open Colab.

## Quick start

```bash
git clone https://github.com/sureshM470/colab-runtime.git
cd colab-runtime
./start-colab.sh
```

The first run downloads Google's image (several GB). Then, in Colab, open
**Connect ▾ → Connect to a local runtime**, paste the `http://127.0.0.1:9000/?token=…` URL it
printed, and click **Connect**.

| Command | Does |
|---|---|
| `./start-colab.sh` | Start, or print the current URL if it's already running |
| `./start-colab.sh logs` | Follow the runtime's logs |
| `./start-colab.sh stop` | Stop it and remove the container |

| Setting | Default | |
|---|---|---|
| `COLAB_HOST_DIR` | `~/colab-content` | The folder shown at `/content/myfiles` |
| `COLAB_PORT` | `9000` | The port on `127.0.0.1` |
| `COLAB_GPU` | detect | `1` always uses the GPU, `0` never |

## Docs

- [SETUP.md](SETUP.md): installing the NVIDIA driver, Docker Engine and the NVIDIA Container Toolkit on
  Ubuntu, step by step with a check after each
- [USAGE.md](USAGE.md): day-to-day use, where files live, using it from another machine over SSH,
  moving files, and fixing common problems

## Security

A local runtime can run any command in the container and read, change or delete everything in the
mounted folder. Only run notebooks you trust, and keep the token URL to yourself. The runtime is
bound to `127.0.0.1`, so nothing else on your network can reach it without your SSH login.

## License

[MIT](LICENSE). Not affiliated with Google; "Colab" and the runtime image belong to Google.
