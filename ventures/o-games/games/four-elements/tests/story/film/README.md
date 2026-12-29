# Filming the story

A build of the Story place in which a bot plays, so a video can be recorded without anybody at the controls. The game itself does not contain any of this.

1. `rojo build tests/story/film/film.project.json -o build/film.rbxl`, open it in Studio.
2. Set attributes on Workspace: `Chapter` (text, such as `Air4`), `Step` and `Phase` (numbers, default 1). Optional: `Element` (default `Fire`), `Seed` (another number is another take).
3. Press Play. The first seconds show the chapter's title. The output window says every five seconds where the bot is (`[film] ...`).

`server/Film.server.luau` decides with the test player of `tests/story/pupil.luau`; `client/Film.client.luau` moves the body, presses the buttons and turns the camera.
