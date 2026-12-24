"""CI only: keep the two test groups this branch needs, drop the other test targets.

Run in Vendor/mlx-swift-lm. The package's full test tree does not compile on the
hosted runners' Swift, on main as well, and SwiftPM builds every test target.
"""
import pathlib
import re
import shutil

pkg = pathlib.Path("Package.swift")
src = pkg.read_text()


def blocks(text):
    """Yield (start, end) of every `.testTarget( ... ),` by bracket depth."""
    at = 0
    while (start := text.find(".testTarget(", at)) != -1:
        depth, i, quoted = 0, start + len(".testTarget"), False
        while True:
            c = text[i]
            if c == '"' and text[i - 1] != "\\":
                quoted = not quoted
            elif not quoted and text.startswith("//", i):
                i = text.index("\n", i)
                continue
            elif not quoted and c == "(":
                depth += 1
            elif not quoted and c == ")":
                depth -= 1
                if depth == 0:
                    break
            i += 1
        end = i + 1
        if text[end] == ",":
            end += 1
        yield start, end
        at = end


kept = 0
for start, end in reversed(list(blocks(src))):
    name = re.search(r'name: "([^"]+)"', src[start:end]).group(1)
    if name == "MLXRunnersTests":
        kept += 1
        continue
    src = src[:start] + src[end:]
assert kept == 1

anchor = src.index('.testTarget(')
src = (
    src[:anchor]
    + """.testTarget(
            name: "EngineDrainTests",
            dependencies: ["MLXLMCommon", .product(name: "MLX", package: "mlx-swift"),
                .product(name: "MLXNN", package: "mlx-swift")],
            path: "Tests/EngineDrainTests"
        ),
        """
    + src[anchor:]
)
pkg.write_text(src)

out = pathlib.Path("Tests/EngineDrainTests")
out.mkdir()
for name in ("CBv2SchedulerLoopTests.swift", "CBv2SchedulerTestSupport.swift"):
    shutil.copy(pathlib.Path("Tests/MLXLMTests") / name, out / name)

loop = out / "CBv2SchedulerLoopTests.swift"
text = loop.read_text()
line = '        XCTAssertLessThan(released, limit / 2, "the cancelled row does not")\n'
assert text.count(line) == 1
loop.write_text(
    text.replace(line, line + '        print("DRAIN held=\\(held) released=\\(released)")\n'))
print("test targets:", re.findall(r'\.testTarget\(\s*name: "([^"]+)"', src))
