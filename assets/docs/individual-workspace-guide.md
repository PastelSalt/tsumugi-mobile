# Tsumugi individual workspace guide

**Applies to:** the individual workspace (one person, no team features)
**Status:** written from the demo, which runs on sample data on your phone and saves and sends nothing. Signed in, the same screens save your own work.

> This guide is the single source for the in-app Help page. Edit this file and the Help page updates with it.

## 1. What the individual workspace is

The individual workspace is for one person working alone: a freelancer, a student, or anyone planning their own work. There are no teammates, assignees, roles, invitations, or sharing settings. Every project, task, and note belongs to you.

Tsumugi connects the *why* behind your work to the *what you made*. A project has an objective. The objective breaks into requirements (what must be true when you are done). Requirements are carried out by tasks, grouped under milestones. Notes keep the writing that goes with them, and every meaningful edit leaves a recorded change. Because these records are linked, you can always answer "why does this exist?" and "what did it turn into?".

### 1.1 What you can do today

- See what needs your attention today on **Home**.
- Add a task in a few seconds with **Quick add**.
- Plan and review work by day, week, or month in **Tasks** and its **Calendar** view.
- Organise work into **Projects**, each with phases, milestones, tasks, requirements, notes, and history, with a **month** view of each.
- Write in **Notes**, your own notepad: a note can stand alone or belong to a project.
- Check progress, requirement coverage, and what is overdue in **Insights**.

### 1.2 What this demo does not do

- It does not save anything. Items you add last until you close and reopen the app.
- Buttons such as Edit project and Mark done on a milestone open a **Preview only** dialog. They show where the action will live but do not change data.
- The demo has no sign-in, sync, or notifications. Tsumugi does not accept image or file uploads at all, by choice.

## 2. Getting around

### 2.1 The five destinations

The bottom bar has four destinations, with a round **+** Quick add button in the middle. The fifth, Insights, is in the account menu:

- **Home:** today at a glance.
- **Projects:** everything you are working on.
- **Tasks:** every task across projects, with Today, Upcoming, Calendar, and All views.
- **Notes:** your notepad.
- **Insights:** three numbers that show where things stand.

Your account menu is the round button at the top right. It lists Insights because the bottom bar has room for only four destinations.

### 2.2 The top bar and Home figures

- **Search or jump to:** the magnifying-glass button opens the search page (see 2.3).
- **Due today and Overdue:** counts of open tasks, shown at the top of Home. Select a task there to open it.

### 2.3 Search or jump to

Select the magnifying-glass button at the top of any tab.

- With nothing typed, you see recent items and common commands.
- Type to find a project, a note, or a page.
- Tap a result to open it. Use the back button to close the page.
- Commands include Quick add a task and New project.

### 2.4 Buttons and gestures

- **+ (middle of the bottom bar):** open Quick add.
- **Back button or swipe:** close a sheet or go back.
- **Drag a sheet up:** show more of a record’s details.

### 2.5 The account menu

Select the round account button at the top right. The menu holds:

- **Insights:** the fifth destination.
- **Account and preferences:** profile and preferences.
- **Developer tools:** shows or hides the developer bar (see 12.2).
- **Help:** opens this guide.
- **Legal:** Privacy Policy, Terms of Service, and Cookie and Local Storage policy.
- **Back to welcome** and **Leave demo.**

## 3. The building blocks

### 3.1 Records

- **Project:** a body of work with an objective, dates, a category, and phases.
- **Milestone:** a dated checkpoint inside a project. Milestones group tasks.
- **Task:** one thing to do. A task has a status, an optional due date, a priority, and may have subtasks.
- **Requirement:** something that must be true when the project is done, with acceptance criteria.
- **Note:** your own writing, with a title, text, tags, and optionally a project.
- **Change:** a recorded edit, such as a new task or a requirement marked met.

### 3.2 How records connect

- A requirement links to the tasks that carry it out.
- A task can link to a milestone, to requirements, and to changes, and can **wait on** other tasks of its project.
- A note can belong to one project.
- A change points at the record it changed.

Open any record and look at the **Why it exists** and **What it becomes** block. The first lists what is above the record (its project, milestone, and requirements). The second lists what follows from it (tasks and changes). Each item is a link.

### 3.3 Statuses

Tsumugi keeps the vocabulary small.

- **Task status:** To do, Doing, Done.
- **Project status:** Planning, Active, On hold, Done. Archived projects are hidden until you ask for them.
- **Milestone state:** Upcoming, Doing, Overdue, Done. This is worked out from dates and tasks, not set by hand.
- **Requirement:** Open or Met. A requirement can also be **Verified**.
- **Project health:** On track, or At risk when the project has an overdue task.

Some labels are flags that sit next to a status: **Blocked**, **High priority**, **Verified**, and **Reviewed**. Colour is never the only signal: every status also has an icon and a word.

### 3.4 Dates

Due dates show as plain words: Today, Tomorrow, In 3 days, or the date. Overdue items say how many days late they are. In this demo, "today" is fixed at 12 November 2026 so the sample data always makes sense.

## 4. Home

Home answers: what needs me today, and what is coming?

- **Three figures:** Due today, Overdue, and In progress.
- **Today:** overdue tasks, tasks due today, and tasks you are already doing. Select a task to open it in Tasks.
- **Up next:** tasks and milestones due in the next seven days.
- **Your projects:** your most recently opened projects with progress. Select **New project** to start one.
- **Recent:** the last records you touched.

### 4.1 First run

When the workspace is empty, Home shows a short checklist of three optional steps: create a project, add a task, and write a note. Tick each off or ignore it. To see this state in the demo, turn on developer tools in Account, then choose "Empty" as the preview state in the account menu.

## 5. Quick add

Quick add creates a task in one line.

1. Tap the round **+** button in the middle of the bottom bar. Press and hold it to choose **New task**, **New project**, or **New note**.
2. Type the task.
3. Check the chips under the field: **project**, **due date**, and **priority**. Tap a chip to change it. A chip you tap wins over what you typed.
4. Tap **Add task**, or press the keyboard’s done key. A confirmation line appears and the field clears. The project stays selected for the next task.
5. Tap **Close** to finish. If you typed something, you are asked before it is thrown away.

On Android you can also press and hold the app icon and choose **Add task**, **Today**, or **Search**.

### 5.1 Quick add shortcuts

You do not have to type these, because the chips do the same job. They are faster once you know them.

- **#project:** puts the task in a project. Type part of its name, for example `#garden`.
- **Day words:** `today`, `tomorrow`, or a weekday such as `fri` set the due date. A weekday means the next one.
- **!** (or `!high`): marks the task as high priority.

Example: `Proof chapter one #garden fri !` creates "Proof chapter one" in Project Garden, due on the next Friday, as high priority.

If you do not name a project, the task goes to the project you used last, or to your first active project. Tasks added this way are marked **Session only**.

## 6. Tasks

Tasks is the one place to see all your work. It has four views, chosen from the tabs under the title.

### 6.1 Today

- Groups: **Overdue**, **Today**, and **In progress**, each with a count. Tasks you finish during this session move to **Done this session**, so you can reopen them. The group names stay at the top of the screen while you scroll.
- An **inline add** field at the top adds a task due today. Type and press the keyboard’s done key.

### 6.2 Upcoming

Open tasks and milestones due in the next 30 days, grouped by day.

### 6.3 Calendar

A month grid of your tasks and milestones. See section 7.

### 6.4 All

Every task in one list, with open tasks first and overdue tasks on top. Finished tasks are in a **Done** group below.

Use the **List / Board** switch to change layout. Board shows three columns: To do, Doing, and Done.

### 6.5 Searching and filtering

- Type in the search box to match task titles.
- Select **Filter** to narrow by project (and by status in the All view). The Filter button shows how many filters are active, and **Clear filters** resets them.
- Your view, filters, and selected task are part of the screen’s link, so the app can return you to exactly what you were looking at.

### 6.6 The task panel

Tap a task to open its details. They slide up from the bottom and can be pulled up to fill the screen. The panel shows the status, flags, notes, link, dates, milestone, what the task waits on, subtasks, updates, and the **Why it exists / What it becomes** block. Its buttons work: **Mark done** (or **Reopen**), **Edit task** (title and notes), **Change status**, and **Mark blocked**. Tap a subtask to tick it. Swipe the sheet down, or use the back button, to dismiss it.

You can also add a **start date** (never after the due date), choose tasks it **waits on** (a choice that would make a loop is not offered; it informs and never blocks), save one web **link**, and add short dated **updates**. Tapping a web address copies it, because the app opens no browser.

### 6.7 Swipe, press and hold, and Undo

Every task row has the same quick actions:

- **Tap the circle** on the left to complete the task. Tap it again to reopen it.
- **Swipe right** to complete (or reopen). **Swipe left** to move it to tomorrow.
- **Press and hold** for the full menu: status, move to tomorrow, pick a date, remove the date, high priority, mark blocked, edit title and notes, open details, and delete.

After each change a message appears at the bottom with **Undo**. It stays about ten seconds, or until you act on it or dismiss it if you use a screen reader. Undo goes back one change at a time, up to twenty. Changes last only until you close the app.

## 7. Calendar

The calendar is a view inside Tasks. Open **Tasks**, then choose **Calendar**.

### 7.1 Reading the calendar

- Weeks start on Monday. Today is outlined.
- Each day lists the tasks due that day as small pills. Milestones that fall due that day are shown with a flag icon.
- Done tasks are crossed out. Overdue tasks are tinted. High priority tasks carry an arrow.
- A day with more items than fit shows "+N more". On a phone, a day shows a count dot instead of pills.
- Days outside the current month are dimmed.

### 7.2 Moving around

- **Previous / Next:** change month.
- **Today:** jump back to the current month.
- The month you are looking at is remembered while you move between tabs.

### 7.3 The day agenda

Select a day. Below the grid you see an agenda for that day: its milestones and tasks, each one opening the full task panel. This is also where you read future plans: select a day next week or next month to see what is scheduled.

### 7.4 Filtering

Use **Filter** to show one project at a time. The search box narrows the pills and the agenda to matching tasks.

## 8. Projects

### 8.1 The list

Projects opens as a set of cards. Each card shows the category, name, short description, status, progress (tasks done out of all tasks), and the next milestone.

- A project with an overdue task shows **At risk**.
- **Session only** marks projects you created in this visit.
- Use **Filter** for status, category, and **Show archived**.

### 8.2 The timeline

Choose **Timeline** to see every milestone from every project on one date axis. A pink line marks today. Bars are tinted by state (done, doing, overdue). Select a bar to open the milestone. On a phone, the timeline becomes a vertical list.

### 8.3 Creating a project

1. Select **New project** (on Projects, on Home, or from the palette).
2. Pick a template: **Software**, **Creative**, **Research**, **Multimedia**, or **Blank**.
3. Give it a name (optional) and select **Create project**.

The template sets the project's phases and adds a starter milestone and a couple of starter tasks. Delete or change them freely. The new project opens straight away and is marked as session only.

## 9. A project page

Open a project from its card. The header shows the name, a short description, the project status, and health. Five tabs sit under it.

### 9.1 Overview

- **Phases:** a row showing where the project is, such as Concept, Outline, Chapter one, Review, Release.
- **Progress:** tasks done, with requirements complete and the number of notes.
- **Next milestone**, **About** (objective, dates, tags), and **Recent changes**.

If unfinished tasks are due after the project's end date, the top of the page says how many.

### 9.2 Work

Switch between **Groups**, **Timeline**, and **Month** at the top. Groups lists tasks under their milestones, with those in no milestone in a **No milestone** group. Month is the project's calendar: it opens on the next deadline, marks the day the project ends, and lists **Next up**, the next five. The bar chart with dragging is on the website.

### 9.3 Specs

Requirements. Each row shows its ID, title, how many acceptance criteria are met, and how many tasks are linked. A row shows **No work yet** when no task is linked.

Open a requirement to read its description and acceptance criteria. A requirement is complete when it is **Met** and **Verified**.

### 9.4 Notes

The notes that belong to this project. **New note** starts one already tied to it.

### 9.5 History

A feed of changes to projects, milestones, tasks, and requirements, newest first, grouped by day. Select a change to see what was affected and what it was linked to.

## 10. Notes

Your notepad. A note is text only and private to you.

- **New note** starts an empty one. Pinned notes come first, then the most recently edited.
- **Search** looks in titles, text, and tags; signed in, it looks in titles, the first lines, and tags. **Filter** by project (or **No project**) and by tag.
- The text **saves by itself** shortly after you stop typing and when you leave the note. In the demo it is kept only until you close the app.
- If the same note was changed somewhere else, you choose **Keep mine** or **Use theirs**.
- **Write** shows the text; **Preview** shows it formatted. Tapping a link copies its address.
- Use the buttons under the title to move it into a project or out of every project, and to edit its tags.
- The **pin** keeps a note at the top. The **bin** deletes it, with **Undo**.
- A note in an archived project can be read but not changed.

Signed in, an account holds up to 500 notes, 50,000 characters each and 2 MB of text altogether. Everything you write across projects, milestones, tasks, requirements, and notes can total 10 MB, with up to 100 projects, 2,000 tasks, and 10,000 links between requirements and tasks. Reaching a limit never deletes anything: shortening, finishing, and deleting always work.

## 11. Insights

Insights keeps to three numbers. Use the **Project** selector to look at one project or all of them.

- **Progress:** done tasks divided by all tasks.
- **Coverage:** requirements that are complete out of all requirements, plus how many have gaps.
- **Overdue:** open tasks and milestones with a date before today. They are listed below so you can act on them.

Under the cards, **By project** compares status, health, and progress. **How these are counted** repeats the definitions.

## 12. Account, preferences, and developer tools

### 12.1 Account

Open the account menu, then **Account and preferences**.

- **Appearance:** choose **System**, **Light**, or **Dark** theme; set the text size (Small to Largest); and turn on **Reduce motion**. These apply at once.
- **Preferences:** **Weeks start on Sunday** changes the Calendar. **Show tips again** brings back the hints about swiping and typing. **Vibration feedback** turns the small taps on or off.
- **Profile:** you can edit your name and email. Edits show an **Edited** chip and a **Reset** link, and last only until you close the app.
- **Reset preferences** returns the settings above to their defaults.

### 12.2 Developer tools

Developer tools are for reviewing the designed screens. Most people never need them.

- Turn them on from the account menu or from Account.
- **Preview state:** Normal, Loading, Empty / first run, or Error. This shows how any page looks in each state.
- **Reset session data:** removes the tasks, projects, and notes you added this session and undoes your changes to the sample ones (in Account, under Developer).

## 13. Everyday workflows

### 13.1 Start a new project

1. Tap the search button, type "New project", and tap the result.
2. Pick a template and name it.
3. On the project page, open **Work** and refine the starter tasks.
4. Open **Specs** and write what must be true when you are done.
5. Link tasks to requirements as you create them.

### 13.2 Plan your week

1. Open **Tasks**, then **Calendar**.
2. Find the week and the days with too much on them.
3. Select a heavy day to see its agenda.
4. Use **Quick add** (the **+** button) with a day word to put new work on a lighter day.
5. Return to **Today** each morning to start.

### 13.3 Clear what is overdue

1. Select **Overdue** at the top of Home.
2. Open each task and decide: do it, change its status, or move it.
3. Check **Insights** to confirm the Overdue number is falling.

### 13.4 Trace a requirement

1. Open the project, then **Specs**, then the requirement.
2. In **What it becomes**, follow the linked tasks.
3. If you see **No task yet**, that is the gap to close.
4. When the criteria are met, mark the requirement **Met**, then **Verified**.

### 13.5 Review what changed

1. Open the project, then **History**.
2. Select a change to see its links.
3. Mark it **Reviewed** when you are happy.

### 13.6 Finish a project

1. Check **Insights** for the project: progress at 100%, coverage complete, nothing overdue.
2. Mark each requirement **Met**, then **Verified**.
3. Set the project status to **Done**. Archive it when you no longer need it on the list.

## 14. On a phone or tablet

- The bottom bar has Home, Projects, Tasks, and Notes, with a round **+** in the middle for Quick add.
- The account button is at the top right. It includes Insights, Help, and the legal links.
- Detail panels slide up from the bottom. Filters open as a bottom sheet.
- The Tasks tab shows a badge with the number of overdue tasks.
- The app follows your phone’s light or dark setting, and your phone’s text size. You can change both in Account.
- The calendar shows a count per day. Select a day to read its agenda.
- Everything works with touch, and with a screen reader or keyboard if you use one.

## 15. Accessibility

- Every control has a label for screen readers, and closing a sheet returns you to where you were.
- Status is shown with an icon and a word as well as colour.
- Text is never smaller than 12 pixels, and controls are at least 48 pixels square.
- Motion is gentle. If your device is set to reduce motion, animations are turned off.
- Screen readers get labels for icon-only buttons, a live message when Quick add succeeds, and headings that follow the page structure.
- Everything you can do by swiping a task is also in the task’s actions menu for screen readers, and in the press-and-hold menu for everyone.
- With a screen reader on, the Undo message stays until you use it or dismiss it.
- Both light and dark themes keep text at a readable contrast, and controls have outlines you can see.

## 16. Frequently asked questions

### Why did my task disappear?

Tasks and projects you add in the demo last only for the visit. Closing and reopening the app removes them. Use **Reset session data** in Account (under Developer) to clear them on purpose.

### Why does a button say "Preview only"?

The action is not connected yet. The dialog shows where it will live and confirms that nothing was changed.

### Why is today 12 November 2026?

The demo fixes the date so overdue, today, and upcoming always match the sample data.

### How do I put a task on a specific date?

Use a day word in Quick add (`tomorrow`, `fri`). Tasks added from the inline field on Today are due today.

### Where did Milestones, Requirements, Assets, Revisions, Documentation, Reports, and Settings go?

They were folded into the five destinations. Milestones are on Projects (Timeline) and each project's Work tab. Requirements are under Specs. Documents became Notes; uploaded files are no longer kept. Revisions are under History. Reports became Insights, and Settings became Account.

### Can I share a link to what I am looking at?

Inside the app, yes: the view, filters, selected record, and calendar month are part of each screen’s link. Sharing links outside the app is not available in the demo.

## 17. Glossary

- **Acceptance criteria:** the checks that show a requirement is met.
- **Coverage:** how many requirements are complete.
- **Lens:** the Why it exists / What it becomes block on a record.
- **Milestone:** a dated checkpoint that groups tasks.
- **Note:** your own writing, with or without a project.
- **Phase:** a stage of the project, such as Concept or Review.
- **Requirement:** something that must be true when the project is done.
- **Session only:** added in this visit and not saved.
- **Specs:** the project tab that holds requirements.

## 18. Coming later

These are not in the individual workspace yet.

- The bar chart on the phone, and use without a connection.
- Notifications and reminders.
- Dragging on the calendar.
- A team workspace with people, roles, and sharing. It will be a separate workspace type so the individual workspace stays simple.
