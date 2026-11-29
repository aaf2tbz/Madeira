# version-in-settings (base 0.2.181: VersionLine.swift, SettingsPages.swift, NewLook.swift)
Cameron Nov 29 ("why is this in credits"): the update check (You have the latest build / Update available steps, GitHub note) was on the Credits page with a second "Version" row and header. Now: Settings' first page, "Updates" section right under the Version row; the Credits page is Credits only.
Off: env.MADEIRA_VERSION_IN_SETTINGS = 0 -> as 0.2.181. Existing switches still work: env.MADEIRA_VERSION_LINE = 0 hides it, env.MADEIRA_UPDATE_CHECK = 0 stops the network check.
Layout: the photo's "Credits" at the far right is the page title centred on a wide iPad page and the photo is cut at the right edge (the tab bar is cut too); I could not prove a layout bug from it. The visible oddity was "Version" twice (header and row), which this removes.
Console look: FluxSettingsRoot reuses NewLookSettingsList for its Overview, so the section shows there too.
NOT compiled (laptop), NOT device-tested.
