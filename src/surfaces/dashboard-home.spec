// ---------------------------------------------------------------------------
// Surface: DashboardHome — the iOS Dashboard row of @navigation
// ---------------------------------------------------------------------------
// The stats bar over the task table, as the web App's dashboard block draws
// them. The iOS nav shell is generated from @navigation (Views/NavShell.swift),
// so the dashboard's second view has to live in a surface, not in a hand edit
// to the shell. The web App keeps its own block, which passes live stats.

@import { StatsBar } from "./stats-bar.spec"
@import { TaskTable } from "./task-table.spec"

surface DashboardHome {
  layout: vertical, gap: spacing.5

  StatsBar(0, 0, 0, 0)
  TaskTable(null, "dashboard")
}
