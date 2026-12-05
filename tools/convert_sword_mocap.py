"""Run with Blender Python. Convert CMU trial 02_07 ASF/AMC to T35 pose samples."""
import json
import math
import re
import sys
from pathlib import Path

from mathutils import Euler, Matrix, Vector

NAMES = ("lfemur", "ltibia", "lfoot", "rfemur", "rtibia", "rfoot",
         "lhumerus", "lradius", "lhand", "rhumerus", "rradius", "rhand")


def rotation(values):
    return Euler(tuple(math.radians(value) for value in values), "XYZ").to_matrix()


def read_capture(asf, amc):
    definitions = {}
    for block in re.findall(r"\bbegin\s+(.*?)\s+end\b", asf.split(":hierarchy")[0], re.S):
        fields = {line.split()[0]: line.split()[1:] for line in block.splitlines() if line.strip()}
        axis = rotation(map(float, fields["axis"][:3]))
        definitions[fields["name"][0]] = (axis, Vector(map(float, fields["direction"])), fields.get("dof", []))
    parents = {}
    for line in asf.split(":hierarchy")[1].splitlines():
        fields = line.split()
        if len(fields) > 1:
            for child in fields[1:]:
                parents[child] = fields[0]
    for frame in re.split(r"(?m)^\d+\s*$", amc)[1:]:
        channels = {}
        for line in frame.splitlines():
            if line.strip():
                name, *values = line.split()
                channels[name] = list(map(float, values))
        world = {"root": rotation(channels["root"][3:])}
        for name, parent in parents.items():
            axis, _, dof = definitions[name]
            angles = dict(zip(dof, channels.get(name, [])))
            local = rotation(angles.get("r" + component, 0) for component in "xyz")
            world[name] = world[parent] @ axis @ local @ axis.transposed()
        yield Vector(channels["root"][:3]), world, definitions


def main(args):
    asf, amc, destination, *window = args
    frames = list(read_capture(Path(asf).read_text(), Path(amc).read_text()))
    if not window:
        for index in range(12, len(frames) - 12, 12):
            current = frames[index][1]["rhumerus"] @ frames[index][2]["rhumerus"][1]
            previous = frames[index - 12][1]["rhumerus"] @ frames[index][2]["rhumerus"][1]
            if current.angle(previous) > 0.4:
                print(index, round(current.angle(previous), 2))
        return
    start, stop = map(int, window)
    origin, initial, _ = frames[start]
    forward = initial["root"] @ Vector((0, 0, 1))
    align = Matrix.Rotation(-math.atan2(forward.x, forward.z), 3, "Y")
    samples = []
    for position, world, definitions in frames[start:stop:2]:
        row = list(align @ (position - origin) * (0.0254 / 0.45))
        for name in ("root", "thorax", "head"):
            q = (align @ world[name]).to_quaternion()
            row.extend((q.x, q.y, q.z, q.w))
        for name in NAMES:
            row.extend(align @ world[name] @ definitions[name][1])
        samples.append([round(value, 5) for value in row])
    Path(destination).write_text(json.dumps({"fps": 60, "frames": samples}, separators=(",", ":")) + "\n")


main(sys.argv[sys.argv.index("--") + 1:])
