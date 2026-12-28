---
name: create-skill
description: Create a new Goose skill that can be invoked from the "/" menu.
---

# create-skill

1. Choose a short ASCII name, for example my-skill.
2. Create the folder %USERPROFILE%\.agents\skills\<name>.
3. Add SKILL.md. At the start of the file, include YAML:
   ---
   name: <name>
   description: when to use this skill
   ---
   Then add short, actionable steps.
4. Run: goose skills list
5. Tell the user it can be invoked as /<name>. If it is missing from the "/" menu, restart Goose or open a new chat.
