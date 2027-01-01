"""Write the two image streams of a EuRoC rosbag as an ASL folder (mav0/cam0, mav0/cam1).

Only needed when a sequence is at hand as a bag. Needs: pip install rosbags==0.10.4 opencv-python-headless "numpy<2"
Usage: bag_to_asl_stereo.py <bag> <output sequence folder> --groundtruth <state_groundtruth_estimate0/data.csv> \
           --stamps Examples/Stereo/EuRoC_TimeStamps/V103.txt
The stamps of the V1 and V2 bags are rounded to 0.1 microseconds, those of the ASL files are not: with --stamps the
images get the names of the ASL release, which the example programs look for.
"""
import argparse
import shutil
from pathlib import Path

import cv2
import numpy as np
from rosbags.highlevel import AnyReader
from rosbags.typesys import Stores, get_typestore

TOPICS = {"/cam0/image_raw": "cam0", "/cam1/image_raw": "cam1"}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bag", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--groundtruth", type=Path, required=True)
    parser.add_argument("--stamps", type=Path)
    args = parser.parse_args()
    names = np.array(args.stamps.read_text().split(), dtype=np.int64) if args.stamps else None

    mav = args.output / "mav0"
    count = dict.fromkeys(TOPICS.values(), 0)
    for camera in count:
        (mav / camera / "data").mkdir(parents=True, exist_ok=True)
    with AnyReader([args.bag], default_typestore=get_typestore(Stores.ROS1_NOETIC)) as reader:
        wanted = [c for c in reader.connections if c.topic in TOPICS]
        for connection, _, raw in reader.messages(connections=wanted):
            msg = reader.deserialize(raw, connection.msgtype)
            if msg.encoding != "mono8":
                raise SystemExit("unexpected image encoding " + msg.encoding)
            stamp = msg.header.stamp.sec * 10**9 + msg.header.stamp.nanosec
            if names is not None:
                nearest = int(names[np.abs(names - stamp).argmin()])
                stamp = nearest if abs(nearest - stamp) < 1000 else stamp
            image = np.frombuffer(msg.data, np.uint8).reshape(msg.height, msg.step)[:, : msg.width]
            camera = TOPICS[connection.topic]
            target = mav / camera / "data" / "{}.png".format(stamp)
            if not cv2.imwrite(str(target), image, [cv2.IMWRITE_PNG_COMPRESSION, 1]):
                raise SystemExit("cannot write {}".format(target))
            count[camera] += 1
    truth = mav / "state_groundtruth_estimate0"
    truth.mkdir(exist_ok=True)
    shutil.copyfile(str(args.groundtruth), str(truth / "data.csv"))
    print(args.output.name, count)


if __name__ == "__main__":
    main()
