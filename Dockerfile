# ORB-SLAM2 (T-RO 2017): monocular, stereo and RGB-D SLAM, without a display, on the CPU.
#
# Build (from the repository root):
#   docker build -t osrr/raulmur__orb_slam2:demo .
# Short check without data (synthetic stereo room):
#   docker run --rm --cpus=4 --memory=24g osrr/raulmur__orb_slam2:demo
# The paper's Tables II and III (give any of the sequences, see docker/orbslam2_demo.py):
#   docker run --rm --cpus=4 --memory=24g -v <data>:/data:ro -v <out>:/out osrr/raulmur__orb_slam2:demo \
#     python3 docker/orbslam2_demo.py --runs 5
#   <data>/euroc/MH_01_easy/mav0/{cam0,cam1,state_groundtruth_estimate0}   EuRoC MAV, ASL format
#   <data>/tum/rgbd_dataset_freiburg1_desk/{rgb,depth,groundtruth.txt}     TUM RGB-D
#   <out> must be writable for the container's user (uid 1000, or add --user "$(id -u):$(id -g)").
#
# Ubuntu 16.04 is one of the systems named in the README: the authors' code compiles there unchanged
# (GCC 5.4, OpenCV 2.4.9, Eigen 3.3). The code uses -march=native: run the image on the kind of CPU that built it.
FROM ubuntu:16.04

ARG JOBS=3
ARG PANGOLIN_TAG=v0.5

RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential ca-certificates cmake git \
      libeigen3-dev libgl1-mesa-dev libgl1-mesa-dri libglew-dev libopencv-dev \
      python3 python3-numpy xauth xvfb \
    && rm -rf /var/lib/apt/lists/*

RUN git clone --depth 1 -b ${PANGOLIN_TAG} https://github.com/stevenlovegrove/Pangolin.git /opt/Pangolin \
    && mkdir /opt/Pangolin/build && cd /opt/Pangolin/build \
    && cmake .. -DCMAKE_BUILD_TYPE=Release -DBUILD_EXAMPLES=OFF -DBUILD_TESTS=OFF \
    && make -j${JOBS} install && ldconfig && rm -rf /opt/Pangolin/build

WORKDIR /opt/ORB_SLAM2
COPY . .

# The steps of build.sh, with a limited number of jobs (build.sh calls "make -j").
RUN for part in Thirdparty/DBoW2 Thirdparty/g2o .; do \
      mkdir -p "/opt/ORB_SLAM2/$part/build" && cd "/opt/ORB_SLAM2/$part/build" \
      && cmake .. -DCMAKE_BUILD_TYPE=Release && make -j${JOBS} || exit 1; \
    done \
    && cd /opt/ORB_SLAM2/Vocabulary && tar -xf ORBvoc.txt.tar.gz

# Copies of the examples without the viewer and with a count of late frames, in docker/bin.
RUN sh docker/build_headless.sh

RUN useradd -m -u 1000 demo && mkdir -p /out && chown demo /out && chmod 1777 /out
ENV OUT_DIR=/out
USER demo
CMD ["python3", "docker/orbslam2_demo.py"]
