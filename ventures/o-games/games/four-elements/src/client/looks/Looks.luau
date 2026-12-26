--!strict
-- Draws the sold and earned looks: effect themes, finishers, win poses, emotes, trails, auras, titles.
-- Owner: shop (stream 7). fx asks it which theme a fighter wears; content/Looks lists them all.
local Looks = {}
-- What a fighter wears, sent by the server: place -> look id.
function Looks.wear(_model: Model, _worn: { [string]: string }) end
-- The theme id worn for an element, or nil for the standard look.
function Looks.theme(_model: Model, _element: string): string? return nil end
return Looks
