#!/usr/bin/env python3
'''Compile every contract under src/ with solc and write ABI bundles to build/.'''

import json
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCES = sorted((ROOT / 'src').glob('*.sol'))
OUT_DIR = ROOT / 'build'


def find_solc():
    binary = shutil.which('solc')
    if binary is None:
        sys.exit('solc not found on PATH')
    return binary


def compile_source(solc, source):
    result = subprocess.run(
        [solc, '--combined-json', 'abi,bin', str(source)],
        check=True,
        capture_output=True,
        text=True,
    )
    return json.loads(result.stdout)


def write_bundles(solc):
    OUT_DIR.mkdir(exist_ok=True)
    for source in SOURCES:
        payload = compile_source(solc, source)
        for name, contract in payload['contracts'].items():
            bundle = {
                'contract': name.split(':')[-1],
                'abi': json.loads(contract['abi']),
                'bytecode': contract['bin'],
            }
            target = OUT_DIR / (bundle['contract'] + '.json')
            target.write_text(json.dumps(bundle, indent=2) + '\n')
            print('wrote ' + str(target.relative_to(ROOT)))


def main():
    solc = find_solc()
    version = subprocess.run(
        [solc, '--version'], check=True, capture_output=True, text=True
    )
    print(version.stdout.strip().splitlines()[-1])
    write_bundles(solc)
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
