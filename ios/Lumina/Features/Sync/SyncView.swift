import LuminaKit
import SwiftUI

/// SCREEN 5: Corpus Callosum — Peer CRDT Sync Topology & Conflict Resolution.
struct SyncView: View {
    @EnvironmentObject private var store: LuminaStore
    @StateObject private var connection = PeerConnectionManager()

    var body: some View {
        let status = store.syncStatus(isContinuous: connection.isContinuousSync)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Topology Canvas
                    GlassCard(accent: .myelinGreen) {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Label("CRDT MESH TOPOLOGY", systemImage: "network")
                                    .font(LuminaTheme.Typography.micro)
                                    .foregroundStyle(Color.myelinGreen)
                                Spacer()
                                Text("● Connected: \(status.connectedPeers) peers")
                                    .font(LuminaTheme.Typography.micro)
                                    .foregroundStyle(Color.myelinGreen)
                            }

                            HStack(spacing: 10) {
                                ForEach(store.peers) { peer in
                                    peerTile(peer)
                                }
                            }

                            HStack(spacing: 14) {
                                statePill(color: .myelinGreen, label: "Synced")
                                statePill(color: .synapseGoldEnd, label: "Pending")
                                statePill(color: .glutamateRed, label: "Conflict")
                                statePill(color: .thoughtMuted, label: "Local")
                            }
                        }
                    }

                    // Sync Breakdown
                    GlassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Label("\(status.docsCount) docs", systemImage: "doc.text")
                                Spacer()
                                Label("\(status.codeCount) code", systemImage: "chevron.left.forwardslash.chevron.right")
                                Spacer()
                                Label("\(status.audioCount) audio", systemImage: "waveform")
                            }
                            .font(LuminaTheme.Typography.caption)
                            .foregroundStyle(Color.thoughtPrimary)

                            Divider().overlay(Color.glassStroke)

                            HStack {
                                Text("\(status.syncedPercentage)% synced · \(status.pendingCount) pending · \(status.conflictCount) conflicts")
                                    .font(LuminaTheme.Typography.micro)
                                    .foregroundStyle(Color.thoughtSecondary)
                                Spacer()
                            }

                            HStack(spacing: 10) {
                                NeuralPillButton(title: "Sync Peers Now", icon: "arrow.triangle.2.circlepath", gradient: .myelinGreen) {
                                    store.triggerSyncNow()
                                }

                                NeuralPillButton(
                                    title: connection.isBonjourActive ? "LAN Live" : "Scan LAN",
                                    icon: "dot.radiowaves.left.and.right",
                                    gradient: .dendriteViolet
                                ) {
                                    connection.toggleBonjourDiscovery()
                                }

                                NeuralPillButton(title: "Keys", icon: "key.fill", gradient: .axonBlue) {
                                    connection.showKeysSheet = true
                                }
                            }

                            Text("Lamport Vector Clock: \(store.vectorClock.totalOperations) ops · LAN peers: \(connection.discoveredLanServices.count)")
                                .font(LuminaTheme.Typography.micro)
                                .foregroundStyle(Color.thoughtMuted)
                        }
                    }

                    // Conflict Resolution Card (if any)
                    if let conflict = store.conflicts.first {
                        GlassCard(accent: .glutamateRed) {
                            VStack(alignment: .leading, spacing: 10) {
                                Label("CRDT CONFLICT DETECTED", systemImage: "exclamationmark.triangle.fill")
                                    .font(LuminaTheme.Typography.micro)
                                    .foregroundStyle(Color.glutamateRed)

                                Text("\"\(conflict.nodeTitle)\" — concurrent edits on \(conflict.localDevice) + \(conflict.remoteDevice)")
                                    .font(LuminaTheme.Typography.subheadline)
                                    .foregroundStyle(Color.thoughtPrimary)

                                HStack(spacing: 8) {
                                    Button("Preview Both") {
                                        connection.showConflictPreview = conflict
                                    }
                                    .buttonStyle(.bordered)

                                    Button("Auto-Merge") {
                                        luminaImpact(.medium)
                                        store.resolveConflict(conflict, strategy: .autoCRDT)
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(.myelinGreen)
                                }
                                .font(LuminaTheme.Typography.micro)
                            }
                        }
                    } else {
                        GlassCard {
                            HStack(spacing: 10) {
                                Image(systemName: "checkmark.seal.fill")
                                    .foregroundStyle(Color.myelinGreen)
                                Text("All Automerge CRDT heads converged cleanly with 0 conflicts.")
                                    .font(LuminaTheme.Typography.subheadline)
                                    .foregroundStyle(Color.thoughtSecondary)
                            }
                        }
                    }
                }
                .padding()
            }
            .background(Color.voidCanvas.ignoresSafeArea())
            .navigationTitle("Corpus Callosum")
            .sheet(item: $connection.showConflictPreview) { conflict in
                ConflictDiffSheet(conflict: conflict) { strategy in
                    store.resolveConflict(conflict, strategy: strategy)
                }
            }
            .sheet(isPresented: $connection.showKeysSheet) {
                NavigationStack {
                    List {
                        Section("End-to-End Encryption") {
                            LabeledContent("Identity Key", value: connection.encryptionKeyFingerprint)
                            LabeledContent("Relay", value: connection.relayEndpoint)
                            Toggle("Continuous WebRTC Mesh", isOn: $connection.isContinuousSync)
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .background(Color.voidCanvas.ignoresSafeArea())
                    .navigationTitle("CRDT Security")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { connection.showKeysSheet = false }
                        }
                    }
                }
                .presentationDetents([.medium])
            }
        }
    }

    private func peerTile(_ peer: PeerDevice) -> some View {
        let color: Color = {
            switch peer.state {
            case .synced: return .myelinGreen
            case .pending: return .synapseGoldEnd
            case .conflict: return .glutamateRed
            case .localOnly: return .thoughtMuted
            }
        }()

        return VStack(spacing: 6) {
            Image(systemName: peer.deviceIcon)
                .font(.title2)
                .foregroundStyle(color)
            Text(peer.name)
                .font(LuminaTheme.Typography.micro)
                .foregroundStyle(Color.thoughtPrimary)
                .lineLimit(1)
            Text("\(peer.transport.rawValue) · \(peer.latencyMs)ms")
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(Color.thoughtSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, 6)
        .background(Color.voidHighlight, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(color.opacity(0.45), lineWidth: 1)
        )
    }

    private func statePill(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(label)
                .font(LuminaTheme.Typography.micro)
                .foregroundStyle(Color.thoughtSecondary)
        }
    }
}

private struct ConflictDiffSheet: View {
    let conflict: SyncConflict
    let onResolve: (CRDTSyncEngine.MergeStrategy) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    GlassCard(accent: .axonBlue) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("LOCAL (\(conflict.localDevice))")
                                .font(LuminaTheme.Typography.micro)
                                .foregroundStyle(Color.axonBlue)
                            Text(conflict.localExcerpt)
                                .font(LuminaTheme.Typography.body)
                                .foregroundStyle(Color.thoughtPrimary)
                        }
                    }

                    GlassCard(accent: .dendriteViolet) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("REMOTE (\(conflict.remoteDevice))")
                                .font(LuminaTheme.Typography.micro)
                                .foregroundStyle(Color.dendriteViolet)
                            Text(conflict.remoteExcerpt)
                                .font(LuminaTheme.Typography.body)
                                .foregroundStyle(Color.thoughtPrimary)
                        }
                    }

                    HStack(spacing: 10) {
                        Button("Keep Local") {
                            onResolve(.keepLocal)
                            dismiss()
                        }
                        .buttonStyle(.bordered)

                        Button("Accept Remote") {
                            onResolve(.acceptRemote)
                            dismiss()
                        }
                        .buttonStyle(.bordered)

                        Button("Auto-Merge CRDT") {
                            onResolve(.autoCRDT)
                            dismiss()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.myelinGreen)
                    }
                }
                .padding()
            }
            .background(Color.voidCanvas.ignoresSafeArea())
            .navigationTitle("Resolve Conflict")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}
