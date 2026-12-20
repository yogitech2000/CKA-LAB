# CKA Practice Lab

A local, self-contained practice environment for the Certified Kubernetes Administrator (CKA) exam.

The lab creates an isolated WSL 2 distribution named `cka-lab`, runs a three-node Kubernetes cluster with kind, and provides 34 graded scenarios across Beginner to Expert levels. It also includes a timed mock-exam mode and a command-line driver named `cka`.

## Features

- 34 graded scenarios with partial-credit scoring
- Beginner, Intermediate, Advanced, and Expert task levels
- 211 total points across the scenario set
- A randomized timed mock exam
- A control-plane node and two worker nodes
- `kubectl`, `kind`, Docker, Helm, and etcd tools inside the lab environment
- Kubernetes `kubectl` completion and CKA-style shell helpers
- Independent cluster reset and rebuild commands

## Requirements

- Windows 11
- WSL 2
- PowerShell
- At least 25 GB of free disk space
- Approximately 8 GB of available memory for the lab cluster
- An internet connection for the initial downloads

The installer downloads an Ubuntu 22.04 WSL root filesystem, Docker tooling, kind, Kubernetes binaries, Helm, and container images.

## Installation

Clone or download this repository, open PowerShell in the repository, and run:

```powershell
cd cka-lab\cka-lab
powershell -ExecutionPolicy Bypass -File .\setup-windows.ps1
```

If WSL 2 is not ready, open PowerShell as Administrator and run:

```powershell
wsl --install --no-distribution
```

Restart Windows when prompted, then rerun the lab installer.

Enter the lab after installation:

```powershell
wsl -d cka-lab
```

## Basic Commands

| Command | Description |
|---|---|
| `cka list` | List all scenarios, levels, domains, points, and scores |
| `cka start 5` | Prepare scenario 5 and display its instructions |
| `cka check 5` | Grade scenario 5 |
| `cka solution 5` | Display the reference solution |
| `cka ssh cp` | Open a shell on the control-plane node |
| `cka ssh w1` | Open a shell on the first worker node |
| `cka ssh w2` | Open a shell on the second worker node |
| `cka mock 15` | Start a timed mock exam with 15 random scenarios |
| `cka timer` | Display the remaining mock-exam time |
| `cka grade` | Grade the current mock exam |
| `cka rebuild` | Delete and recreate the cluster |
| `cka down` | Stop the lab cluster |
| `cka up` | Start or recreate the cluster |

Scenario answer files are stored in `/opt/cka/<task-number>/`. Starting a scenario again resets that scenario.

## Cluster Layout

The kind cluster is named `cka` and contains:

- `cka-control-plane` - control-plane node
- `cka-worker` - worker node
- `cka-worker2` - second worker node

Inside the lab, the shell provides `k` for `kubectl`, `$do` for `--dry-run=client -o yaml`, and `$now` for `--force --grace-period=0`.

## Isolation and Cleanup

The lab uses a dedicated WSL distribution. Docker, kind, Kubernetes, and lab tools remain inside `cka-lab`; Windows drives are disabled after installation and the lab cannot launch Windows programs.

WSL 2 memory limits and disk use can be managed from Windows. Pause the cluster with:

```powershell
wsl --shutdown
```

Remove the lab and all of its files with:

```powershell
cd cka-lab\cka-lab
powershell -ExecutionPolicy Bypass -File .\setup-windows.ps1 -Uninstall
```

## Practice Workflow

1. Run `cka list` to review scenarios and domains.
2. Run `cka start <number>` to prepare and display a scenario.
3. Complete the task using `kubectl`, official documentation, and the node shells as needed.
4. Run `cka check <number>` to calculate the score.
5. Review the reference solution only after attempting the task independently.
6. Repeat scenarios that score below 100% and use timed mock exams to build speed.

For CKA tasks, confirm the active context, verify resources after changes, and test the expected behavior rather than relying only on command success.

## Known Environment Limits

- kind nodes are containers, so tasks involving real `kubeadm init`, `kubeadm join`, or `kubeadm upgrade` workflows are not fully reproduced.
- Installing containerd, CRI tooling, system networking, or a CNI from scratch is not the primary lab workflow.
- No external ingress or Gateway implementation is installed. The lab provides Gateway API CRDs and objects, while NetworkPolicy behavior is provided by kindnet.
- Scenarios marked as cluster-breaking should be run one at a time.
- The hardcoded Kubernetes node image is `kindest/node:v1.34.0`. It can be overridden for a rebuild:

  ```bash
  KIND_NODE_IMAGE=kindest/node:v1.xx.y cka rebuild
  ```

Use the official CNCF/Linux Foundation CKA documentation to confirm the Kubernetes version and exam rules for the relevant exam period.

## Troubleshooting

If an installation fails:

1. Run the installer again after confirming WSL 2 is initialized.
2. Use `-Uninstall` to remove a partial lab installation, then retry from a clean state.
3. Check available disk and memory.
4. If the cluster is damaged, run `cka rebuild`.
5. If the cluster cannot be reached, run `cka up`.

## Repository Layout

- `cka-lab/cka-lab/setup-windows.ps1` - Windows WSL 2 installer and uninstaller
- `cka-lab/cka-lab/linux/cka` - the `cka` command-line interface
- `cka-lab/cka-lab/linux/install.sh` - in-distro tool installation
- `cka-lab/cka-lab/linux/tasks/` - scenario setup and grading scripts
