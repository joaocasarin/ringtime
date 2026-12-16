enum MirrorVisibility {
    /// Every mirror shows while editing and while Ringtime itself is in front, so clicking into the app to
    /// change a mirror never hides it.
    static func shows(editMode: Bool, ringtimeInFront: Bool, onlyWithSourceInFront: Bool, sourceInFront: Bool) -> Bool {
        editMode || ringtimeInFront || !onlyWithSourceInFront || sourceInFront
    }
}
