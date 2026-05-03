<<<<<<< HEAD
# GVHMR-GMR-pipeline
=======
# GVHMR + GMR Pipeline

End-to-end pipeline from a monocular video to humanoid-robot motion: **video → SMPL/SMPL-X → robot joint trajectories → visualization / video**.

- [GVHMR](GVHMR/) — World-grounded SMPL human motion recovery from monocular video (SIGGRAPH Asia 2024)
- [GMR](GMR/) — General Motion Retargeting from SMPL-X / BVH / FBX to a range of humanoid robots (Unitree G1, Booster T1/K1, Fourier N1, etc.)
- [run_pipeline.sh](run_pipeline.sh) — One-shot script that wires the two together, with One Euro jitter filtering and side-by-side comparison plots

## Repository layout

```
.
├── GVHMR/              # video → SMPL motion estimation
├── GMR/                # SMPL-X → humanoid retargeting
├── smpl/               # SMPL neutral model (SMPL_NEUTRAL.pkl)
├── smplx/              # SMPL-X models (NEUTRAL/MALE/FEMALE)
├── run_pipeline.sh     # end-to-end driver
└── pose-to-SMPLX-master.zip
```

## Setup

The pipeline relies on two conda environments, one per sub-project:

```bash
# GVHMR inference environment
conda create -n gvhmr python=3.10 -y
conda activate gvhmr
cd GVHMR && pip install -e . && cd ..

# GMR retargeting environment
conda create -n gmr python=3.10 -y
conda activate gmr
cd GMR && pip install -e .
conda install -c conda-forge libstdcxx-ng -y
```

Detailed install notes: [GVHMR/docs/INSTALL.md](GVHMR/docs/INSTALL.md) and [GMR/README.md](GMR/README.md).

SMPL / SMPL-X body models are already shipped under [smpl/](smpl/) and [smplx/](smplx/); GMR expects SMPL-X under `GMR/assets/body_models/smplx/`.

## Quick start

```bash
./run_pipeline.sh --video path/to/clip.mp4 --robot unitree_g1
```

Options:

| Flag | Default | Description |
| --- | --- | --- |
| `--video` | (required) | Input video path |
| `--robot` | `unitree_g1` | Target robot (`unitree_g1`, `booster_t1`, `booster_k1`, `stanford_toddy`, `fourier_n1`, `engineai_pm01`, `kuavo_s45`, `hightorque_hi`, `galaxea_r1pro`, ...) |
| `--min_cutoff` | `1.0` | One Euro Filter min cutoff frequency (smaller = smoother) |
| `--beta` | `0.05` | One Euro Filter speed coefficient (larger = better tracking of fast motion) |

## Pipeline stages

1. **GVHMR inference** — `GVHMR/tools/demo/demo.py --video <...> --static_cam`, produces `GVHMR/outputs/demo/<stem>/hmr4d_results.pt`
2. **V1 raw retarget** — `GMR/scripts/gvhmr_to_robot.py` maps SMPL to robot joints and records a demo video
3. **V2 One Euro filter** — `GMR/scripts/smooth_motion.py` smooths root_pos / dof_pos / root_rot, then `vis_robot_motion.py` re-renders
4. **Comparison plots** — Foot / torso xyz traces plus raw-vs-filter comparison plots

## Outputs

Everything lands in `GMR/videos/`, prefixed with the video stem `<stem>` and robot name `<robot>`:

| File | Contents |
| --- | --- |
| `<stem>_<robot>.pkl` | V1 raw robot motion |
| `<stem>_<robot>_smoothed.pkl` | V2 One Euro smoothed motion |
| `<stem>_<robot>_demo.mp4` | V1 MuJoCo render |
| `<stem>_<robot>_smoothed_demo.mp4` | V2 render |
| `<stem>_<robot>_foot_xyz_mm.png` | Foot trajectory plot (one per version) |
| `<stem>_<robot>_compare.png` | Foot raw vs filter comparison |
| `<stem>_<robot>_compare_torso.png` | Torso raw vs filter comparison |

## Running stages individually

If you only need one stage, bypass `run_pipeline.sh`:

```bash
# GVHMR only
conda activate gvhmr
python GVHMR/tools/demo/demo.py --video <video> --static_cam

# Retarget only
conda activate gmr
python GMR/scripts/gvhmr_to_robot.py \
  --gvhmr_pred_file GVHMR/outputs/demo/<stem>/hmr4d_results.pt \
  --robot unitree_g1 \
  --save_path GMR/videos/out.pkl \
  --record_video

# Smooth only
python GMR/scripts/smooth_motion.py --motion_pkl GMR/videos/out.pkl --min_cutoff 1.0 --beta 0.05

# Visualize only
python GMR/scripts/vis_robot_motion.py --robot unitree_g1 --robot_motion_path GMR/videos/out.pkl
```

## Citation

```bibtex
@inproceedings{shen2024gvhmr,
  title={World-Grounded Human Motion Recovery via Gravity-View Coordinates},
  author={Shen, Zehong and Pi, Huaijin and Xia, Yan and Cen, Zhi and Peng, Sida and Hu, Zechen and Bao, Hujun and Hu, Ruizhen and Zhou, Xiaowei},
  booktitle={SIGGRAPH Asia Conference Proceedings},
  year={2024}
}
```

Licenses: [GMR/LICENSE](GMR/LICENSE), [GVHMR/LICENSE](GVHMR/LICENSE).
>>>>>>> 54c4799 (upload GVHMR_HMR)
