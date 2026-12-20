# CKA local lab (Windows 11 + WSL2 + kind)

34 graded, KodeKloud-style scenarios (Beginner -> Expert, 211 points), a timed mock exam and a `cka` command.
Everything lives in ONE disposable WSL distro called `cka-lab`.

## Install (about 15-25 min, mostly downloads)
1. Unzip this folder, e.g. to `C:\Users\Yogi\cka-lab`
2. WSL must exist. If `wsl --status` fails, run once in an *Administrator* PowerShell: `wsl --install --no-distribution`, reboot.
3. In a normal PowerShell inside the folder:
   `powershell -ExecutionPolicy Bypass -File .\setup-windows.ps1`
4. Practise: `wsl -d cka-lab` then `cka list`

## Why it cannot hurt your laptop
- Own WSL distro `cka-lab`. Docker, kind, kubectl live only inside it. Nothing installed on Windows.
- After install, Windows drives are NOT mounted in it and it cannot launch Windows programs.
- WSL2 caps itself at ~50% of your RAM (about 8 GB). The 3-node cluster needs roughly 4-5 GB.
- Pause: `cka down` (or `wsl --shutdown`). Delete everything: `.\setup-windows.ps1 -Uninstall`.

## Commands
| command | what |
|---|---|
| `cka list` | tasks, levels, points, your scores |
| `cka start 5` | build scenario 5 and show the task (run again = reset) |
| `cka check 5` | grade it (per-item ✔/✘) |
| `cka solution 5` | reference solution (peek last) |
| `cka ssh cp` / `w1` / `w2` | shell on a node (like `ssh` in the exam) |
| `cka mock 15` | 15 random tasks, 120-minute timer, sheet at `/opt/cka/mock-exam.md`; `cka timer`, `cka grade` |
| `cka rebuild` | fresh cluster if something is badly broken (~3 min) |

Your answers/files go to `/opt/cka/<task number>/`. Tasks 30-33 break the cluster on purpose; do them one at a time.
In the shell, `k`, `$do` (`--dry-run=client -o yaml`), `$now` and tab-completion are pre-set; set up the same in the real exam.

## Your week (Sat 19 Dec = today)
| day | time | do |
|---|---|---|
| Sat | whole day | install; tasks 1-17. Redo any task below full score without the solution |
| Sun | whole day | tasks 18-28; evening: `cka mock 8` (timed, ~1 h) |
| Mon | 1-2 h | 29-30 etcd backup/restore twice (it is on almost every exam), 28 |
| Tue | 1-2 h | 31-34 troubleshooting; redo 31-33 until you need under 8 min each |
| Wed | 1-2 h | redo every task you scored <100% on; practise docs search (kubernetes.io) |
| Thu | 1-2 h | `cka mock 15` full 2 h (or two 1 h halves) |
| Fri | 1-2 h | `cka grade all`, redo weakest domain, relax early |

Exam rules of thumb: 66% passes and partial credit counts, so never leave a task blank; skip anything over ~8 minutes and return;
always `kubectl config use-context` as the task says; verify every change (`get`, `describe`, a test pod).

## Honest limits
- Not rehearsable here (a kind node is a container): `kubeadm upgrade` of a cluster, `kubeadm init/join`, installing a CNI (Calico/Flannel),
  installing containerd/cri-dockerd + sysctl. Practise these by reading the matching kubernetes.io pages and typing the commands
  into a notes file; they are searchable in the exam docs.
- No ingress/gateway controller is installed (checks look at the objects). NetworkPolicies are really enforced by kindnet.
- The lab runs Kubernetes v1.34. Reports I found put the exam anywhere from v1.35 to v1.37; check the CNCF/Linux Foundation CKA page
  for the current version. To change: `KIND_NODE_IMAGE=kindest/node:v1.xx.y cka rebuild` (needs a kind release that supports it).
- I could not run this on a real machine. Scripts were syntax-checked and the task texts/solutions load, but first-run hiccups
  (a download URL, a timing issue) are possible. Send me the error text and I will fix it fast.
