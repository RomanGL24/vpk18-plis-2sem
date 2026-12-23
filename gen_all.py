"""Полная генерация регистрового пространства:
1) dsp_regs_pkg.sv, dsp_regs.sv  — RegblockExporter (peakrdl-regblock)
2) HTML-документация              — HtmlExporter (peakrdl-html)
Запуск: python gen_all.py
"""
from systemrdl import RDLCompiler, RDLCompileError
from peakrdl_regblock import RegblockExporter
from peakrdl_regblock.cpuif.avalon import Avalon_Cpuif_flattened
from peakrdl_regblock.udps import ALL_UDPS
from peakrdl_html import HTMLExporter

rdlc = RDLCompiler()
for udp in ALL_UDPS:
    rdlc.register_udp(udp)

try:
    rdlc.compile_file("dsp_regs.rdl")
    root = rdlc.elaborate()
except RDLCompileError:
    raise SystemExit(1)

RegblockExporter().export(
    root,
    "generated",
    cpuif_cls=Avalon_Cpuif_flattened,
    module_name="dsp_regs",
    package_name="dsp_regs_pkg",
)
print("Regblock: OK")

HTMLExporter().export(root, "doc")
print("HTML doc: OK")