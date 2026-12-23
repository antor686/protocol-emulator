"""Tiny Tapeout IHP CMOS5L SRAM power-stripe plugin (Apache-2.0 example)."""
import os
from decimal import Decimal
from librelane.config import Variable
from librelane.steps import Step
from librelane.steps.odb import OdbpyStep
HERE = os.path.dirname(os.path.abspath(__file__))
@Step.factory.register()
class ExtendPowerStripes(OdbpyStep):
    id = "Project.ExtendPowerStripes"
    name = "Extend Power Stripes Over the IHP SRAM"
    config_vars = [
        Variable("EXTEND_STRIPES_LAYER", str, "SRAM power-column layer", default="Metal4"),
        Variable("EXTEND_STRIPES_CLEARANCE", Decimal, "Signal-pin clearance", units="µm", default=Decimal("0.24")),
        Variable("EXTEND_STRIPES_PIN_FACE_MARGIN", Decimal, "Macro pin-face margin", units="µm", default=Decimal("3")),
        Variable("EXTEND_STRIPES_SRAM_ARRAY_EVERY_OTHER", bool, "Add SRAM array stripe pairs", default=False),
    ]
    def get_script_path(self):
        return os.path.join(HERE, "odb_stripes.py")
    def get_command(self):
        cmd = super().get_command() + ["--layer", self.config["EXTEND_STRIPES_LAYER"],
            "--clearance", str(self.config["EXTEND_STRIPES_CLEARANCE"]),
            "--pin-face-margin", str(self.config["EXTEND_STRIPES_PIN_FACE_MARGIN"])]
        if self.config["EXTEND_STRIPES_SRAM_ARRAY_EVERY_OTHER"]:
            cmd += ["--sram-array-every-other"]
        return cmd
