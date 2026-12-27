import SwiftUI

struct CriticalAlertSoundSettingView: View {
    @EnvironmentObject private var store: Store
    @FetchRequest(sortDescriptors: []) private var prefs: FetchedResults<Preference>

    private var currentSound: CriticalAlertSound {
        let identifier = prefs
            .first { $0.key == Store.prefKeyCriticalAlertSound }?
            .value
        return CriticalAlertSound.resolved(from: identifier)
    }

    var body: some View {
        NavigationLink(destination: CriticalAlertSoundPickerView()) {
            HStack {
                Text("Critical alert tone")
                    .foregroundColor(.primary)
                Spacer()
                Text(currentSound.title)
                    .foregroundColor(.gray)
            }
        }
    }
}

struct CriticalAlertSoundPickerView: View {
    @EnvironmentObject private var store: Store
    @FetchRequest(sortDescriptors: []) private var prefs: FetchedResults<Preference>

    private var currentSound: CriticalAlertSound {
        let identifier = prefs
            .first { $0.key == Store.prefKeyCriticalAlertSound }?
            .value
        return CriticalAlertSound.resolved(from: identifier)
    }

    var body: some View {
        List {
            Section(
                footer: Text("Played for max priority notifications when critical alerts are on. Preview uses the media volume and respects the silent switch.")
            ) {
                ForEach(CriticalAlertSound.allCases) { sound in
                    Button {
                        store.saveCriticalAlertSound(sound)
                        CriticalAlertSoundPreview.play(sound)
                    } label: {
                        HStack {
                            Text(sound.title)
                                .foregroundColor(.primary)
                            Spacer()
                            if sound == currentSound {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.accentColor)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Critical alert tone")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            CriticalAlertSoundPreview.stop()
        }
    }
}
