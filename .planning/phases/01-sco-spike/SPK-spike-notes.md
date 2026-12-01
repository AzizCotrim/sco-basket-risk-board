# Phase 1 spike notes

Findings that do not belong to one requirement note. Measured on 2026-12-01 in `sco-ce-setup-sco-1`, namespace `SC`. The probe script (`build/spike/embedded-python.cos`) is gitignored (D-09).

## Embedded Python (D-10)

Question: does Embedded Python run inside the SCO container, so Phase 2 can build `BasketRisk.Humidity.Risk` in Python? This probe proves only that it runs. No `BasketRisk.Humidity.Risk`, no stub class and nothing compiled into namespace `SC`.

Calls, one command per line, run with `bash build/spike/run-cos.sh build/spike/embedded-python.cos embedded-python`:

```
set sys=##class(%SYS.Python).Import("sys") write "@@PY version=",sys.version,!
set m=##class(%SYS.Python).Import("math") set r=m.sqrt(16) write "@@PY sqrt16=",r,!
write "@@PY sqrt16-ok=",(r=4),!
```

Output (`build/spike/out/embedded-python.log`):

```
@@PY version=3.12.3 (main, Aug 31 2026, 10:18:26) [GCC 13.3.0]
@@PY sqrt16=4
@@PY sqrt16-ok=1
STEP-OK python
SCRIPT-END
```

Conclusion: Embedded Python works in this image. `##class(%SYS.Python).Import(...)` loads a Python 3.12.3 module from ObjectScript, a method call on it (`math.sqrt(16)`) returns a value to ObjectScript, and the ObjectScript comparison `r=4` is 1. The runner reported no IRIS error. The Python version is read from `sys.version`; `$system.Python.Version()` and `%GetPythonRuntimeLibrary()` do not exist in this image and were not called. No fallback (zone RH index in ObjectScript) is needed for the Embedded Python requirement.

Not tested here, left to Phase 2: compiling a `[ Language = python ]` class method through `$system.OBJ.LoadDir`, passing a `%DynamicArray` or `%DynamicObject` into Python, and which third-party packages are importable.
