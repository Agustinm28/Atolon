import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "platform/kde"))
import stream


def node(id, serial):
    return {"id": id, "type": "PipeWire:Interface:Node", "info": {"props": {"object.serial": serial}}}


def port(id, node, side, channel, number=0, **more):
    return {"id": id, "type": "PipeWire:Interface:Port",
            "info": {"props": {"node.id": node, "port.direction": side, "audio.channel": channel, "port.id": number, **more}}}


def link(id, source, target):
    return {"id": id, "type": "PipeWire:Interface:Link", "info": {"output-port-id": source, "input-port-id": target}}


SINKS = [node(1, 100), port(11, 1, "in", "FL"), port(12, 1, "in", "FR", 1), port(13, 1, "out", "FL", **{"port.monitor": True}),
         node(2, 200), port(21, 2, "in", "FR"), port(22, 2, "in", "FL", 1)]
APP = [node(3, 300), port(31, 3, "out", "FL"), port(32, 3, "out", "FR", 1), link(90, 31, 11), link(91, 32, 12)]
OTHER = [node(4, 400), port(41, 4, "out", "FL"), link(95, 41, 11)]


class Stream(unittest.TestCase):
    def test_moves_only_that_stream_by_channel(self):
        self.assertEqual(stream.plan(SINKS + APP + OTHER, "300", "200"), ([(31, 22), (32, 21)], [90, 91]))

    def test_same_output_changes_nothing(self):
        self.assertEqual(stream.plan(SINKS + APP, 300, 100), ([], []))

    def test_mono_goes_to_every_speaker(self):
        self.assertEqual(stream.plan(SINKS + OTHER, 400, 200), ([(41, 21), (41, 22)], [95]))

    def test_missing_output_keeps_the_sound(self):
        self.assertEqual(stream.plan(SINKS + APP, 300, 999), ([], []))


if __name__ == "__main__":
    unittest.main()
