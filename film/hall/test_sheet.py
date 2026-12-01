"""Tests of the designs' sheet (run with the inkwash venv): the clay picture needs only the passes a reference has."""
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.expanduser("~/agents/skills/painted-film/scripts"))

import sheet  # noqa: E402


def passes(path):
    """A reference frame's passes as the engine writes them now: no albedo."""
    k = path.split(".")[-2]
    if k == "normal":
        return {"X": np.zeros((4, 6)), "Y": np.zeros((4, 6)), "Z": np.ones((4, 6))}
    if k == "depth":
        return {"V": np.full((4, 6), 5.0)}
    raise FileNotFoundError(path)


class Clay(unittest.TestCase):
    def test_clay_without_albedo(self):
        with tempfile.TemporaryDirectory() as d:
            with open(os.path.join(d, "f.json"), "w") as fh:
                json.dump({"camera": {"R": np.eye(3).tolist()}}, fh)
            with mock.patch.object(sheet.refio, "read_exr", passes):
                img = sheet.clay(os.path.join(d, "f"))
        self.assertEqual((img.shape, img.dtype), ((4, 6, 3), np.uint8))
        self.assertGreater(img.min(), 0)


if __name__ == "__main__":
    unittest.main()
