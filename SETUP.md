# Colab local runtime on Ubuntu

Run each step on the Ubuntu PC and check the result before moving on.

**No NVIDIA GPU?** It still works, on the CPU: skip steps 1, 3 and 5. `start-colab.sh` sees there's no
usable GPU and starts without one. It needs an x86-64 (Intel or AMD) processor: Google only publishes the
image for that, so on an Apple Silicon Mac it would run very slowly under emulation. Other GPUs (AMD,
Intel) aren't used: the image only supports NVIDIA's CUDA.

## 1. NVIDIA driver (GPU only)

```bash
nvidia-smi
```

A table with your GPU, driver version and CUDA version means you're done. If the command is missing or can't talk to the driver:

```bash
sudo apt update
ubuntu-drivers devices          # shows the recommended driver
sudo ubuntu-drivers install
sudo reboot
```

Then run `nvidia-smi` again.

## 2. Docker Engine (apt, not Snap)

Remove any Snap or distro Docker first (errors about packages not installed are fine):

```bash
sudo snap remove docker 2>/dev/null
for p in docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc; do sudo apt-get remove -y $p; done
```

Add Docker's apt repo and install:

```bash
sudo apt-get update
sudo apt-get install -y ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}") stable" \
  | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
```

Check: `sudo docker run --rm hello-world`

## 3. NVIDIA Container Toolkit (GPU only)

```bash
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey \
  | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list \
  | sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' \
  | sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list
sudo apt-get update
sudo apt-get install -y nvidia-container-toolkit
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```

## 4. Run docker without sudo

```bash
sudo usermod -aG docker $USER
```

Log out and back in (or run `newgrp docker`), then check with `docker ps` (no sudo).

## 5. Test GPU access from a container (GPU only)

```bash
docker run --rm --gpus all ubuntu nvidia-smi
```

This should print the same table as step 1.

## 6. Start the Colab runtime

```bash
./start-colab.sh
```

Your files live in `~/colab-content` on the PC (made on the first run), shown in Colab at
`/content/myfiles`. It's outside this repo, so a `git pull` or a fresh clone never touches it.
To show another folder: `COLAB_HOST_DIR=~/projects ./start-colab.sh`.

It prints `GPU: on (<your GPU>)`, or `GPU: off, running on the CPU`. To choose yourself:
`COLAB_GPU=1 ./start-colab.sh` (always use the GPU) or `COLAB_GPU=0 ./start-colab.sh` (CPU only).

The first run pulls a large image, which takes a while. The script prints `http://127.0.0.1:9000/?token=...`.
In Colab, open **Connect ▾ → Connect to a local runtime**, paste the URL, and connect.

Check in a notebook cell:

```python
!nvidia-smi                                        # GPU only
import torch; print(torch.cuda.is_available())      # True with a GPU, False on the CPU
!ls /content/myfiles
```

**After the PC restarts:** the runtime starts again by itself, but with a new token. Run
`./start-colab.sh` again (on the PC, or over SSH) to print the new URL; it doesn't restart anything.

Other commands: `./start-colab.sh logs` follows the logs, and `./start-colab.sh stop` stops the runtime. `COLAB_PORT` and `COLAB_HOST_DIR` override the port and the mounted folder.

## Day to day, and from other machines

See [USAGE.md](USAGE.md): starting and stopping, where files live, connecting from another machine
over SSH, moving files, and fixing common problems.

## Security

The runtime can read and delete anything in the mounted folder. Only run notebooks you trust. Port 9000 is bound to 127.0.0.1 only, so other machines can't reach it except through SSH.
