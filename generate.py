import sys
from systemrdl import RDLCompiler, RDLCompileError
from peakrdl_regblock import RegblockExporter
from peakrdl_regblock.cpuif.avalon import Avalon_Cpuif_flattened
from peakrdl_regblock.udps import ALL_UDPS

input_files = [
    "dsp_regs.rdl"
]

rdlc = RDLCompiler()

for udp in ALL_UDPS:
    rdlc.register_udp(udp)

try:
    for input_file in input_files:
        rdlc.compile_file(input_file)
    root = rdlc.elaborate()
except RDLCompileError:
    sys.exit(1)

exporter = RegblockExporter()
exporter.export(
    root,
    "generated",
    cpuif_cls=Avalon_Cpuif_flattened,
    module_name="dsp_regs",
    package_name="dsp_regs_pkg"
)
print("Generator: OK. See 'generated' folder.")