//
//  HistoryView.swift
//  Outsmart
//
//  Created by Zahraa on 11/12/2026.
//  Implemented by Nabaa Hamza on 15/12/2026.
//  Shows every game the player has finished, newest first,
//  with a filter for each game mode.
//

import SwiftUI

struct HistoryView: View {

    @Environment(AuthViewModel.self) private var auth
    @State private var viewModel = HistoryViewModel()
    @State private var selectedMode: GameMode? = nil   // nil = show all

    // Only used by the Xcode preview (skips Firestore)
    var previewRecords: [GameRecord]? = nil

    private var filteredRecords: [GameRecord] {
        guard let selectedMode else { return viewModel.records }
        return viewModel.records.filter { $0.mode == selectedMode }
    }

    var body: some View {

        ZStack {

            AppColors.lightBeige
                .ignoresSafeArea()

            VStack(spacing: 16) {

                Text("History")
                    .font(.system(size: 32))
                    .fontWeight(.bold)
                    .foregroundStyle(AppColors.darkRed)

                // Mode filter
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        FilterChip(title: "All", isSelected: selectedMode == nil) {
                            selectedMode = nil
                        }

                        ForEach(GameMode.allCases) { mode in
                            FilterChip(title: mode.rawValue, isSelected: selectedMode == mode) {
                                selectedMode = mode
                            }
                        }
                    }
                    .padding(.horizontal, 25)
                }

                // Content
                if viewModel.isLoading {
                    ProgressView()
                        .tint(AppColors.darkRed)
                        .frame(maxHeight: .infinity)

                } else if !viewModel.errorMessage.isEmpty {
                    Text(viewModel.errorMessage)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 25)
                        .frame(maxHeight: .infinity)

                } else if filteredRecords.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 50))
                            .foregroundStyle(.gray)

                        Text("No games yet")
                            .font(.system(size: 20))
                            .fontWeight(.semibold)
                            .foregroundStyle(.black)

                        Text("Games you finish will show up here.")
                            .font(.system(size: 16))
                            .foregroundStyle(.gray)
                    }
                    .frame(maxHeight: .infinity)

                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(filteredRecords) { record in
                                HistoryCard(record: record)
                            }
                        }
                        .padding(.horizontal, 25)
                        .padding(.bottom, 20)
                    }
                }
            }
            .frame(maxWidth: 450)
            .padding(.top, 10)
        }
        .task {
            if let previewRecords {
                viewModel.records = previewRecords
            } else {
                await viewModel.loadHistory(userID: auth.player?.id)
            }
        }
    }
}

// One game in the list
struct HistoryCard: View {

    let record: GameRecord

    var body: some View {

        HStack(spacing: 14) {

            Text(record.mode.icon)
                .font(.system(size: 28))
                .frame(width: 52, height: 52)
                .background(AppColors.lightBlue.opacity(0.6))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(record.quizTitle)
                    .font(.system(size: 18))
                    .fontWeight(.semibold)
                    .foregroundStyle(.black)
                    .lineLimit(1)

                Text("\(record.mode.rawValue) • \(record.category)")
                    .font(.system(size: 14))
                    .foregroundStyle(.gray)

                Text(record.playedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.system(size: 13))
                    .foregroundStyle(.gray)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text("\(record.score) pts")
                    .font(.system(size: 18))
                    .fontWeight(.bold)
                    .foregroundStyle(AppColors.darkRed)

                Text("\(record.correctAnswers)/\(record.totalQuestions) correct")
                    .font(.system(size: 13))
                    .foregroundStyle(.black)

                if let placement = record.placement, record.playerCount > 1 {
                    Text(placement == 1 ? "🏆 Won" : "#\(placement) of \(record.playerCount)")
                        .font(.system(size: 13))
                        .fontWeight(.semibold)
                        .foregroundStyle(.black)
                }
            }
        }
        .padding(14)
        .background(.white.opacity(0.7))
        .cornerRadius(15)
    }
}

// Capsule button used for the mode filter
struct FilterChip: View {

    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15))
                .fontWeight(.medium)
                .foregroundStyle(isSelected ? AppColors.lightBeige : AppColors.darkRed)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(isSelected ? AppColors.darkRed : Color.white)
                .clipShape(Capsule())
                .overlay {
                    Capsule().stroke(AppColors.darkRed, lineWidth: 1)
                }
        }
    }
}

#Preview {
    NavigationStack {
        HistoryView(previewRecords: GameRecord.samples)
    }
    .environment(AuthViewModel())
}
