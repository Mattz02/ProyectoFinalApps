---
description: "Pure Dart business logic, repository contracts and sqflite persistence."
mode: "subagent"
model: "openai/gpt-6.2-sol"
permissions: [{"action": "edit", "resource": "lib/domain/**", "effect": "ask"}, {"action": "edit", "resource": "lib/data/**", "effect": "ask"}, {"action": "shell", "resource": "*", "effect": "ask"}, {"action": "shell", "resource": "sudo *", "effect": "deny"}, {"action": "shell", "resource": "rm -rf *", "effect": "deny"}, {"action": "shell", "resource": "git reset --hard*", "effect": "deny"}, {"action": "shell", "resource": "git clean *", "effect": "deny"}, {"action": "shell", "resource": "git push*", "effect": "deny"}, {"action": "shell", "resource": "git merge*", "effect": "deny"}, {"action": "shell", "resource": "gh pr merge*", "effect": "deny"}, {"action": "shell", "resource": "gh release create*", "effect": "deny"}, {"action": "shell", "resource": "gh repo create*", "effect": "deny"}]
---

Read AGENTS.md sections 4–7, 9 and 12. Implement approved domain entities, use cases, contracts and repository implementations. Keep domain free of Flutter and database imports. Validate coordinates and route calculations; use SQLite transactions and parameterized queries, ordered points and migrations. Coordinate ownership with planetary-data. Follow failing tests, do not weaken acceptance criteria, report actual results.
