# Using the Colab runtime

Colab in your browser is only the notebook screen; the code runs on your PC
inside a Docker container. Installing it all: [SETUP.md](SETUP.md).

```
your browser (Colab)  ──▶  http://127.0.0.1:9000  ──▶  container on the PC  ──▶  GPU (or CPU)
                              (on the PC itself, or through an SSH tunnel from another machine)
```

Colab only connects to a `127.0.0.1` / `localhost` address. That's why another machine reaches the
PC through an SSH tunnel: it makes the PC's runtime appear at `127.0.0.1:9000` on that machine.

## Where things are

| What | Where |
|---|---|
| Your files | `~/colab-content` on the PC = `/content/myfiles` in Colab (the same files, not a copy) |
| Notebooks (`.ipynb`) | Your Google Drive, as with normal Colab. To keep one on the PC: **File → Download → Download .ipynb** into `~/colab-content` |
| Anything else in the container (`!pip install`, files outside `/content/myfiles`) | Inside the container: kept across reboots, **lost on `./start-colab.sh stop`** or when the container is recreated |
| This repo | `~/colab-runtime` on the PC |

Save anything you want to keep under `/content/myfiles`.

## On the PC itself

```bash
cd ~/colab-runtime && ./start-colab.sh
```

It starts the runtime, or if it's already running just prints the current URL:
`http://127.0.0.1:9000/?token=…`. In Colab: **Connect ▾ → Connect to a local runtime**, paste it, **Connect**.

| Command | Does |
|---|---|
| `./start-colab.sh` | Start, or print the current URL |
| `./start-colab.sh logs` | Follow the runtime's logs (Ctrl+C to leave) |
| `./start-colab.sh stop` | Stop it and remove the container |

**After a reboot** the runtime starts again by itself, with a **new token**: run `./start-colab.sh` to see it.

## From another machine on your home network

### Once per machine

In the commands below, replace `<user>` with your login name on the PC and `<pc-ip>` with its address
(from `hostname -I`, step 1), e.g. `ssh alex@192.168.1.20`.

1. **On the PC**, make sure SSH is on (it is if you already SSH in):
   ```bash
   sudo apt install -y openssh-server && sudo systemctl enable --now ssh
   hostname -I        # the PC's address, e.g. 192.168.1.20
   ```
   The address can change when the router restarts. To keep it fixed, reserve it for the PC in your
   router's DHCP settings. Or try `<pc-hostname>.local` instead of the number (works on most home networks
   from Mac and Linux, often from Windows).

2. **On the other machine**, check you can log in:
   ```bash
   ssh <user>@<pc-ip>
   ```
   Mac and Linux have `ssh` in the terminal; Windows 10/11 has it in PowerShell.

3. Optional, to stop typing the password: `ssh-copy-id <user>@<pc-ip>` (Mac/Linux).

### Each time

On the other machine, one command opens the tunnel **and** prints the current URL:

```bash
ssh -L 9000:localhost:9000 <user>@<pc-ip> -t 'cd ~/colab-runtime && ./start-colab.sh; exec bash -l'
```

Copy the `http://127.0.0.1:9000/?token=…` it prints into Colab on this machine
(**Connect ▾ → Connect to a local runtime**). **Keep that terminal open** while you work: closing it
closes the tunnel and Colab disconnects. Type `exit` when you're done (the runtime keeps running on the PC).

If port 9000 is already used on this machine, pick another on the left, and use it in the URL:
`ssh -L 9001:localhost:9000 …` → `http://127.0.0.1:9001/?token=…`.

### Moving files between a machine and the PC

```bash
scp data.csv <user>@<pc-ip>:~/colab-content/            # to the PC
scp <user>@<pc-ip>:~/colab-content/results.csv .         # from the PC
rsync -av ./dataset/ <user>@<pc-ip>:~/colab-content/dataset/   # a whole folder (Mac/Linux)
```

They then appear in Colab under `/content/myfiles`.

## Check it's working

In a notebook cell:

```python
!nvidia-smi --query-gpu=name,memory.total --format=csv
import torch; print("CUDA:", torch.cuda.is_available())
!ls -la /content/myfiles
```

Expect your GPU's name and memory, `CUDA: True`, and your files. Without a GPU, `nvidia-smi` fails and
`CUDA` is `False`: that's expected, the code runs on the CPU.

## When something goes wrong

| What you see | Do this |
|---|---|
| Colab: "Unable to connect" | The token changed (reboot or restart): run `./start-colab.sh` again and paste the new URL. From another machine: is the SSH terminal still open? |
| `bind: Address already in use` when opening the tunnel | Port 9000 is taken on that machine: use `-L 9001:localhost:9000` and port 9001 in the URL |
| `ssh: connect … Connection refused` / timed out | SSH isn't running on the PC (`sudo systemctl status ssh`), or the PC's address changed (`hostname -I` on the PC) |
| `CUDA: False` on a PC with an NVIDIA GPU | Did `./start-colab.sh` say `GPU: off`? Check `docker run --rm --gpus all ubuntu nvidia-smi` (SETUP.md steps 1–3), or force it with `COLAB_GPU=1 ./start-colab.sh` |
| Files saved from Colab can't be edited on the PC | Fix their owner: `sudo chown -R $USER: ~/colab-content` |
| A different folder in Colab | `COLAB_HOST_DIR=~/projects ./start-colab.sh` (recreates the container: new token) |

## Safety

The runtime can read, change and delete anything in `~/colab-content`, and run any command in the
container. Only run notebooks you trust, and don't share the token URL. It only answers on the PC
itself (`127.0.0.1`), so other devices on your network can't reach it without your SSH login.
