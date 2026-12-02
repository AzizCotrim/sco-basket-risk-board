---
status: diagnosed
trigger: "BasketRisk.Humidity.Service replay does not advance after Docker restart + SetSetting CallInterval=30/Today=2026-12-11 (hung ~5 min). Report() shows every zone last=2026-11-20T00:00, hb=1, no issues, @@COMPLETE 0, unchanged 20 s apart. Ens_Util.Log reportedly ErrJobNotStopped for Service job ~18:42-18:43 UTC 2026-12-02. (diagnose-only)"
created: 2026-12-02T00:00:00Z
updated: 2026-12-02T19:30:00Z
mode: diagnose-only (goal: find_root_cause_only), symptoms_prefilled
constraints: read-only; no Enable/SetSetting/Install/UpdateProduction/Stop/Start/Recover; no container restart; no edits under src/ scripts/ data/ sco-ce-setup/ sco-workbench/ dataset/
---

## Current Focus

bug_class: Concurrency (order violation / lost-signal race inside Ensemble job control) leading to a deterministic, stable deadlock
hypothesis: CONFIRMED -- Service job 1755 is blocked forever in SendRequestSync (no timeout) on msg 1957, queued at 18:40:47.139 to BasketRisk.Humidity.Process, whose job was stopped 5 ms earlier by the Apply() UpdateProduction retry loop and never restarted; Ens.Host.queueRequestSync ignores Terminate, so every further stop fails (ErrJobNotStopped) and the production stays @@NEEDSUPDATE 1.
test: done (read-only): Ens_Util.Log, Ens.MessageHeader, Ens.Job:Enumerate, Ens.Queue:Enumerate, %SYS.ProcessQuery, ProductionNeedsUpdate reason, IRISLIB source of Stop/StopJobs/DeQueue/queueRequestSync/OnTask/Start
expecting: n/a
next_action: return ROOT CAUSE FOUND to the orchestrator; the author decides on recovery (UpdateProduction(60,0) first, force-stop fallback) and on the code changes
reasoning_checkpoint:
  hypothesis: "The replay is stuck because Service job 1755 waits forever for a reply to msg 1957 from a Process that has no running job; the Process was stopped (and not restarted) by our Apply() retry, which itself was triggered by a lost stop signal racing a 30 s stop timeout against the 30 s CallInterval."
  confirming_evidence:
    - "Msg 1957 Status=2 Queued in queue BasketRisk.Humidity.Process (Count=1), ReturnQueueName _SyncCall:1755, created 18:40:47.139, highest header id"
    - "Job 1755 EVTW at +157^Ens.Queue.1, Ens.Job Status=dequeuing _SyncCall:1755, zero commands in 15 s"
    - "No Process/Operation job; ProductionNeedsUpdate reason: Process and Operation need a new job"
    - "Ens_Util.Log: Process 1754 / Operation 1756 stopped at 18:40:47.134 by job 1705; ErrJobNotStopped for 1755 at 30/40/50/60 s; no restart after"
    - "IRISLIB queueRequestSync: Continue:$IsObject(tResponseHeader)=0 loops on Terminate; StopJobs kills the request on timeout"
  falsification_test: "If starting the Process (UpdateProduction(60,0)) does NOT get msg 1957 processed and the Service does not move to hour 02:00 within ~30 s, the deadlock hypothesis is wrong."
  fix_rationale: "Recovery: start the missing Process/Operation jobs so 1957 gets its reply. Prevention: a finite SendRequestSync timeout removes the infinite wait; a stop timeout longer than CallInterval + one cycle, and one UpdateProduction per change (no retry loop, batched settings) remove the trigger."
  blind_spots: "Why Ens.ScheduleHandler ran UpdateProduction (no scheduled items); exact ms when StopJobs killed the 1755 Terminate flag (inferred from source + 30 s timeout, not logged); the unhealthy window (Health.Log rotated)."
  candidate_causes:
    - "code: Service.cls:114 SendRequestSync without timeout (deadlock amplifier)"
    - "code/config: Setup.Production.Apply() stop timeouts 10..60 s with retry loop vs CallInterval=30; two SetSetting calls restart the Service twice within ms"
    - "environment: Ensemble framework lost-signal behaviour (signals only existing queues; Stop/StopJobs delete Terminate on timeout) + concurrent Ens.ScheduleHandler UpdateProduction"
    - "environment (eliminated): container restart / unhealthy / weather-mock"
  and_gate: "yes -- the stall needs all three: (1) an infinite sync wait in the Service, (2) the Process stopped while a sample is in flight, which needed the retry loop stopping all three hosts after (3) a lost stop signal during the Service's first cycle with stop timeout <= CallInterval."

## Symptoms

expected: Service advances one replay hour per CallInterval (30 s); ZoneState.last moves forward each cycle.
actual: Report() shows every zone last=2026-11-20T00:00, hb=1, no issues, @@COMPLETE 0, unchanged across readings 20 s apart.
errors: Ens_Util.Log reportedly ErrJobNotStopped for the Service job around 18:42-18:43 UTC 2026-12-02. iris.sh SetSetting CallInterval=30 Today=2026-12-11 hung ~5 min. Container unhealthy for a while afterwards (now healthy).
reproduction: Docker restart (sco-1 + weather-mock exited 255/signal 15) -> weather_up.sh (replay) -> SetSetting CallInterval=1 Today=2026-11-26 (worked to 2026-11-26T23:00, issues created) -> SetSetting CallInterval=30 Today=2026-12-11 (hung ~5 min) -> replay restarted from 2026-11-20T00:00 and stuck.
started: 2026-12-02 ~18:42 UTC after the second SetSetting.

## Eliminated

- hypothesis: Service is running but erroring each cycle (fetch or send failures)
  evidence: no Ens_Util.Log error from BasketRisk.Humidity.Service after 18:40:17; job 1755 executes zero commands (EVTW); msg 1957 was built from a successful fetch at 18:40:47.139
  timestamp: 2026-12-02T19:25Z

- hypothesis: adapter timer not firing / Service job dead
  evidence: job 1755 alive, Ens.Job Status=dequeuing Detail=_SyncCall:1755 -- it is inside SendRequestSync, not in the CallInterval wait
  timestamp: 2026-12-02T19:25Z

- hypothesis: Process erroring on hour 01:00 (Embedded Python / Step)
  evidence: msg 1957 Status=2 Queued, never dequeued; the Process has no job (Ens.Job, %SYS.ProcessQuery 1754 absent)
  timestamp: 2026-12-02T19:22Z

- hypothesis: container/IRIS instability (Docker restart, unhealthy period) caused the stall
  evidence: messages.log clean after 18:34:08; RestartCount 0; the stall is fully explained by Ens job/queue state at 18:40:47
  timestamp: 2026-12-02T19:22Z

- hypothesis: weather-mock unreachable
  evidence: Service fetched successfully at 18:40:17 and 18:40:47 (msgs 1953, 1957 carry samples)
  timestamp: 2026-12-02T19:22Z

## Evidence

- timestamp: 2026-12-02T19:17Z
  checked: src/BasketRisk/Humidity/Service.cls, Process.cls, ZoneState.cls, Setup/Production.cls (code read)
  found: Service keeps Cursor/NeedsReset/ReplayDone in memory, OnInit sets Cursor=0 NeedsReset=1 (any host restart restarts replay from hour index 0 = 2026-11-20T00:00 and resets issues). SendRequestSync to Process has no timeout (waits forever). Process.Step saves ZoneState.LastHour BEFORE sending to the Operation. SetSetting -> prod.%Save() -> Apply(): UpdateProduction(10,0) then up to 5 retries with 20..60 s timeouts while ProductionNeedsUpdate (10+20+30+40+50+60 = 210 s per call; two SetSetting calls ~ 7 min worst case).
  implication: if the Process had received hour 01:00, at least DOCK would show last=01:00. All zones at 00:00 => hour 01:00 was never processed by Process. The ~5 min hang is consistent with Apply() exhausting its retries because ProductionNeedsUpdate stayed true.

- timestamp: 2026-12-02T19:17Z
  checked: docker ps / docker inspect
  found: sco-ce-setup-sco-1 StartedAt 2026-12-02T18:33:02Z, healthy, RestartCount 0. weather-mock container is named sco-ce-setup-weather-mock-1 (up 44 min).
  implication: container has not restarted since 18:33 UTC; the stuck state is inside IRIS.

- timestamp: 2026-12-02T19:18Z
  checked: Production.Status() and Report() (read-only)
  found: Service enabled=1 pool=1, Adapter CallInterval=30, Today=2026-12-11; @@RUNNING 1; @@NEEDSUPDATE 1 (!). Report: @@SOURCE mode=replay today=2026-12-11, @@COMPLETE 0, all 4 zones last=2026-11-20T00:00 hb=1, no issues.
  implication: the running production still does NOT match the saved config -- the last UpdateProduction did not complete. Some host is in a not-reconciled state.

- timestamp: 2026-12-02T19:20Z
  checked: Ens_Util.Log TimeLogged >= 2026-12-02 18:30 (BasketRisk hosts + director entries), IDs 256-358
  found: |
    18:33:09 start Process 1085, Service 1086, Operation 1087 (container boot).
    18:33:25-26 (job 1155 = SetSetting #1/#2) Service restarted twice -> 1164 today=2026-11-26. 18:36:19 1164 "replay complete at 2026-11-26T23:00".
    18:39:56.896 job 1705 (SetSetting CallInterval=30): stop 1164 OK, start 1711 (today=2026-11-26).
    18:39:56.917 job 1705 (SetSetting Today=2026-12-11): stop 1711 -> 18:40:06.925 "Failed to stop job '1711' within 10 seconds" (Type 3 warning).
    18:40:06.95 job 1705 retry: stops Process 1085, Operation 1087, Service 1711; starts Process 1723, Service 1724 (today=2026-12-11), Operation 1725.
    18:40:06.977 Ens.ScheduleHandler job 1095 (a SECOND, concurrent updater): stops 1723/1724/1725; 18:40:17.034 "Failed to stop job '1724' within 10 seconds"; starts Process 1754, Service 1755 (today=2026-12-11), Operation 1756.
    18:40:17.072 job 1705 retry: stops 1724, 1754 (Process), 1755 (Service), 1756 (Operation). 18:40:47.134: 1724 stopped, Process 1754 stopped, Operation 1756 stopped, "Failed to stop job '1755' within 30 seconds".
    18:40:47 / 18:41:27 / 18:42:17 / 18:43:17: job 1705 retries stop of 1755 -> fails within 40, 50, 60 s. No further entries.
    NO "started" entry for Process or Operation after 18:40:17.
  implication: (see next entry) After 18:40:47 the Process (1754) and Operation (1756) were stopped and never restarted; Service job 1755 (today=2026-12-11, started 18:40:17) refused to stop. The "ErrJobNotStopped" in the report corresponds to these Type-3 "Failed to stop job" lines (18:40:06 - 18:43:17). Two updaters (job 1705 = our Apply() retry loop, and Ens.ScheduleHandler 1095) raced.

- timestamp: 2026-12-02T19:22Z
  checked: Ens.MessageHeader since 18:39:50 for BasketRisk hosts
  found: |
    Sessions 1944 (Service 1711), 1949 (Service 1724), 1953 (Service 1755): each a Reset sample hour 0 -> Process -> reset request -> Operation, all Status 9 Completed (1953 done 18:40:17.133 -> this is the ZoneState hour 00:00 seen in Report).
    Msg 1957: created 18:40:47.139, Service -> Process, BasketRisk.Humidity.Sample body 1935, ReturnQueueName _SyncCall:1755, Status 2 (QUEUED), never processed. Nothing after it.
    Process job 1754 was stopped at/before 18:40:47.134 (log 338), 5 ms before msg 1957 was queued.
  implication: CONFIRMED deadlock. Service 1755 is blocked in SendRequestSync (no timeout) waiting for a reply to 1957, which sits in the queue of a Process that has no job. Job 1705 (UpdateProduction) would only restart the Process/Operation after 1755 stops, and 1755 cannot stop while blocked. Each stop request to a Service that arrived while it was inside SendRequestSync (1711 at +3 ms, 1724 at +9 ms, 1755 at +1 ms of its call) failed the first timeout.

- timestamp: 2026-12-02T19:25Z
  checked: %SYS.ProcessQuery for 1755/1705/1095/1754/1756; Ens.Job:Enumerate; Ens.Queue:Enumerate; ^Ens.JobRequest(1755)
  found: Job 1755 ALIVE, State=EVTW at +157^Ens.Queue.1 (event wait in DeQueue), Ens.Job: ConfigName=BasketRisk.Humidity.Service Status=dequeuing Detail=_SyncCall:1755 State=Alive. Jobs 1754 (Process), 1756 (Operation), 1705 (SetSetting session) do not exist. Ens.Job has NO entry for BasketRisk.Humidity.Process or BasketRisk.Issue.Operation. Queue BasketRisk.Humidity.Process Count=1 (msg 1957); _SyncCall:1755 Count=0. ^Ens.JobRequest(1755) empty.
  implication: CONFIRMED current state: only the Service job runs, blocked forever waiting on its sync reply; Process and Operation have no running job although Enabled=1 in the config (that is why @@NEEDSUPDATE 1).

- timestamp: 2026-12-02T19:26Z
  checked: Ens_Util.Log director rows (ConfigName empty), IDs 271-360
  found: 1705 update #1 (CallInterval=30) 18:39:56.890-.904 "updated". Update #2 (Today) 18:39:56.912 -> ErrJobNotStopped 1711 (10 s) -> Apply() retries UpdateProduction(20) 18:40:06.942 "updated" (restarted all 3) -> Ens.ScheduleHandler 1095 UpdateProduction 18:40:06.971 restarts all 3 again (ErrJobNotStopped 1724 within 10 s, "updated" 18:40:17.063) -> 1705 retry UpdateProduction(30) 18:40:17.065 stops 1724,1754,1755,1756 -> ErrJobNotStopped 1755 (30 s) -> retries (40, 50, 60 s) each only try to stop 1755 and fail; last row 360 at 18:43:17.193. Ens.ScheduleHandler also ran UpdateProduction at 18:39:56.905 (up-to-date) -- it runs right after each of our updates.
  implication: Apply() total wait 10+20+30+40+50+60 = 210 s + ScheduleHandler overlap = the ~5 min "hang" of iris.sh (18:39:56 -> 18:43:17 = 3 min 21 s for the second call alone). Each UpdateProduction attempt that hits ErrJobNotStopped stops the other items and does not restart them; the final attempt left Process/Operation stopped. Container unhealthy period is not needed to explain the stall.

- timestamp: 2026-12-02T19:35Z
  checked: IRISLIB source (read via %Dictionary.MethodDefinition): Ens.Job.Stop, Ens.Queue.DeQueue, Ens.Host.queueRequestSync, Ens.BusinessService.OnTask, Ens.Job.Start, Ens.Queue.SignalAllJobs
  found: |
    Ens.Job.Stop: sets $$$EnsJobRequest(job)=Terminate, SignalAllJobs(job), waits Lock +$$$EnsJobLock(job):pTimeout, then Kill $$$EnsJobRequest UNCONDITIONALLY -> a stop that times out withdraws its Terminate request.
    SignalAllJobs: signals only queues that already exist and are registered to the job.
    Ens.Host.queueRequestSync: While 1 { DeQueue(_SyncCall:job, pTimeout) ... Continue:$IsObject(tResponseHeader)=0 } -> when DeQueue returns because of ShouldTerminate (no message, not timed out) the loop just waits again. With pTimeout=-1 (our SendRequestSync default) the host can only leave on a reply, never on a graceful stop.
    Ens.Queue.DeQueue: creates the queue on first use (line 8); checks ShouldTerminate only after a signal wake-up (line 108), never on timeout.
    Ens.BusinessService.OnTask: after Adapter.OnTask waits CallInterval via DeQueue("SystemSignal:"_$Job, ~CallInterval-0.1 rounded up).
    Ens.Job.Start: For { If ..ShouldTerminate() Quit ... tInstance.OnTask() } -- one check per cycle.
    Ens.Job.StopJobs (the method that logged the stops): line 23 set Terminate, 33 SignalAllJobs, 44 Lock +EnsJobLock:pTimeout, 47 Kill EnsJobRequest unconditionally, 50 ErrJobNotStopped. Same behaviour as Stop(), and StopJobs has no force option.
  implication: |
    A stop request that arrives during the Service's FIRST OnTask after start (before SystemSignal:<job> exists) only signals _SyncCall:<job>, which queueRequestSync ignores; the Service then sleeps the full CallInterval with no signal. If Stop() times out first, the Terminate flag is deleted before the Service's next ShouldTerminate check, and the Service runs another cycle.
    Fits every failure: 1711 (stop +12 ms after start, during first cycle, 10 s timeout < 30 s interval), 1724 (stop +14 ms, 10 s timeout), 1755 (stop +10 ms, during sync call 1953; Stop timeout 30 s == CallInterval 30 s; flag killed ~18:40:47.07, Service checked ~18:40:47.13 -> ran OnTask -> msg 1957 at 18:40:47.139 to the just-stopped Process -> blocked forever; later stops at 40/50/60 s land in the sync wait and are ignored).

- timestamp: 2026-12-02T19:25Z
  checked: %SYS.ProcessQuery(1755) sampled at 19:25:00.440 and 19:25:15.440; Ens.MessageHeader 1957; last header id
  found: both samples State=EVTW cmds=26587 grefs=773 at +157^Ens.Queue.1 (zero activity, identical to the earlier reading). Msg 1957 Status=2 TargetQueueName=BasketRisk.Humidity.Process. Highest MessageHeader id = 1957 (no message in the namespace for ~44 min).
  implication: stable deadlock, not slow progress.

- timestamp: 2026-12-02T19:26Z
  checked: Ens.Director.ProductionNeedsUpdate(.reason); UpdateProduction signature; Ens_Config.Item with Schedule
  found: reason = "1 new job for config item 'BasketRisk.Humidity.Process' needs to be started. 1 new job for config item 'BasketRisk.Issue.Operation' needs to be started." The Service is NOT listed. UpdateProduction(pTimeout=10,pForce=0,pCalledByScheduleHandler=0). Enabled items with a Schedule = 0.
  implication: a single UpdateProduction should only START Process + Operation (no stop of 1755). The Process would then dequeue 1957, reply to _SyncCall:1755, and the Service would continue at hour 02:00 with no reset. Why Ens.ScheduleHandler ran UpdateProduction at 18:39:56.905 and 18:40:06.971 is unexplained (no scheduled items).

- timestamp: 2026-12-02T19:22Z
  checked: docker logs since 18:30, messages.log (grep -a) after 18:34, /irisHealth.sh, iris qlist, Health.Log
  found: no IRIS event after 18:34:08 except "1 SSL/TLS X.509 Certificate(s) have expired" (severity 3): Entrust Root CA expired 2026-11-27, used by SSL config "BasketRisk.OpenMeteo". The health check fails when the qlist status is not ok/warn. qlist status is "warn" now. Health.Log keeps only the last 5 probes (19:18-19:22 UTC, rc=0). docker events history query hung and was killed.
  implication: no IRIS-level fault (no lock/journal/crash). The unhealthy window cannot be reconstructed. Hypothesis (unverified): the severity-3 certificate alert briefly set the qlist status to alert. Either way it is not needed to explain the stall.

## Resolution

root_cause: "Deadlock between BasketRisk.Humidity.Service job 1755 and the production update: 1755 is blocked forever in SendRequestSync (Service.cls:114, no timeout) on msg 1957, queued at 18:40:47.139 to BasketRisk.Humidity.Process, whose job (1754) had been stopped 5 ms earlier by the UpdateProduction(30) retry in BasketRisk.Setup.Production.Apply() and never restarted because UpdateProduction aborts on ErrJobNotStopped; Ensemble's queueRequestSync ignores Terminate, so the Service can never stop and the production stays out of sync (Process and Operation have no job); trigger: two back-to-back SetSetting calls stopped the Service during its first cycle, when the stop signal is lost (no SystemSignal queue yet) and StopJobs withdraws the Terminate request on timeout -- with stop timeouts 10/20/30 s <= CallInterval 30 s the Service could not stop in time, and the Apply() retry loop (racing a concurrent Ens.ScheduleHandler UpdateProduction) stopped all three hosts together."
fix: "NOT APPLIED (diagnose-only). Proposed recovery: do ##class(Ens.Director).UpdateProduction(60,0) (starts the Process + Operation only; Service continues at hour 02:00). Fallback: do ##class(Ens.Job).Stop(1755,10,1) then do ##class(Ens.Director).UpdateProduction(60,0) (replay restarts from 2026-11-20T00:00). Prevention (author decides values): finite SendRequestSync timeout in Service; Apply() single UpdateProduction with timeout > CallInterval + HTTP timeout + sync timeout, no retry loop; batch settings in one save/one update."
verification: "n/a (diagnose-only)"
files_changed: []
