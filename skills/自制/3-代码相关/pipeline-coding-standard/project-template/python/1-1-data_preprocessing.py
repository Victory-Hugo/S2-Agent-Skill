#!/usr/bin/env python3
"""Step 1-1: 读取输入的 TSV 文件并写入处理后的 TSV 文件."""

import argparse
import csv


def run(input_path, output_path, jobs):
    with open(input_path, newline="") as src, open(output_path, "w", newline="") as dst:
        reader = csv.DictReader(src, delimiter="\t")
        writer = csv.DictWriter(dst, fieldnames=reader.fieldnames, delimiter="\t")
        writer.writeheader()
        writer.writerows(reader)
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", required=True, help="Input TSV")
    parser.add_argument("--output", required=True, help="Output TSV")
    parser.add_argument("--jobs", required=True, type=int, help="Number of jobs")
    args = parser.parse_args(argv)
    return run(args.input, args.output, args.jobs)


if __name__ == "__main__":
    raise SystemExit(main())
