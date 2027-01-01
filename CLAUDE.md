# CLAUDE.md

Guidance for working in this repository.

## What it is

ORB-SLAM2 (Mur-Artal and Tardos, T-RO 2017, arXiv 1610.06475): feature-based SLAM for monocular, stereo and RGB-D
cameras, with loop closing, relocalization and map reuse. C++11, GPLv3. DBoW2 and g2o are included in `Thirdparty/`.

## Build

`./build.sh` builds DBoW2, g2o, the library (`lib/libORB_SLAM2.so`) and the examples, and unpacks the vocabulary. It
calls `make -j` without a limit. Needs Pangolin, OpenCV 2.4.3 or later (3.x works) and Eigen 3.1 or later. On Ubuntu
16.04 (GCC 5.4, OpenCV 2.4.9) with Pangolin v0.5 it compiles without changes. `-march=native` is set in all three parts.

## Run

    Examples/Stereo/stereo_euroc Vocabulary/ORBvoc.txt Examples/Stereo/EuRoC.yaml <cam0/data> <cam1/data> \
        Examples/Stereo/EuRoC_TimeStamps/MH01.txt
    Examples/RGB-D/rgbd_tum Vocabulary/ORBvoc.txt Examples/RGB-D/TUM1.yaml <sequence> \
        Examples/RGB-D/associations/fr1_desk.txt

The examples open the Pangolin viewer, hold the camera rate with `usleep` and write `CameraTrajectory.txt` in the
current folder. No frame is dropped; a slow computer only makes the run longer and gives the mapping threads another
share of the time. Results differ a little between runs (several threads).

## Architecture

- `src/System.cc`: starts the threads, entry points `TrackMonocular`, `TrackStereo`, `TrackRGBD`, writes trajectories.
- `src/Tracking.cc`: pose of every frame, keyframe decision, relocalization. Runs in the caller's thread.
- `src/LocalMapping.cc`: new points, local bundle adjustment, culling of keyframes.
- `src/LoopClosing.cc`: loop detection, Sim3/SE3 correction, pose graph, full bundle adjustment in its own thread.
- `src/ORBextractor.cc`, `ORBmatcher.cc`, `Frame.cc` (stereo matching), `Optimizer.cc` (all g2o problems).
- `src/Viewer.cc`, `FrameDrawer.cc`, `MapDrawer.cc`: Pangolin; off when the last argument of `System` is false.

## Docker (replication)

- `Dockerfile`: Ubuntu 16.04, Pangolin v0.5, the upstream code without changes, CPU only. Usage is in its header.
- `docker/build_headless.sh`: copies of three examples with the viewer off and two more lines of output.
- `docker/orbslam2_demo.py`: runs the sequences found in `/data`, compares with Tables II and III; without data it runs
  a synthetic stereo room (`docker/synthetic_room.py`). `--viewer` runs the authors' own programs under Xvfb.
- `docker/trajectory_error.py`: error as in the TUM benchmark (rigid alignment, no scale).
- `docker/bag_to_asl_stereo.py`: EuRoC bag to ASL folder, only if a sequence is at hand as a bag.

The EuRoC ground truth is the pose of the IMU body, the output of ORB-SLAM2 that of the left camera (7 cm apart). Move
one to the other before computing the error: without that the median RMSE of V1_01 is 0.087 m instead of 0.035 m, that of
V1_02 0.063 m instead of 0.020 m (see upstream issue 270).
