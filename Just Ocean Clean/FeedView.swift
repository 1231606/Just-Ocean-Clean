import AVFoundation
import SwiftUI
import UIKit

struct FeedView: View {
    @Environment(AppStore.self) private var store
    let onCompose: () -> Void
    @State private var selectedPostID: UUID?

    private var posts: [CommunityPost] {
        store.data.communityPosts.sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        ZStack(alignment: .top) {
            if posts.isEmpty {
                EmptyState(
                    symbol: "play.rectangle",
                    title: "Your Feed starts here",
                    message: "Share a cleanup photo, video, or update with the community."
                )
                .padding(.horizontal, 22)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(OceanTheme.canvas)
            } else {
                ScrollView(.vertical) {
                    LazyVStack(spacing: 0) {
                    ForEach(posts) { post in
                        FeedPostPage(post: post, isActive: selectedPostID == post.id)
                            .containerRelativeFrame([.horizontal, .vertical])
                            .id(post.id)
                    }
                    }
                }
                .scrollTargetLayout()
                .scrollPosition(id: $selectedPostID)
                .scrollTargetBehavior(.paging)
                .scrollIndicators(.hidden)
                .background(.black)
                .clipped()
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Community")
                        .font(.title2.weight(.bold))
                    Text("Posts from your community.")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.82))
                }
                Spacer()
            }
            .foregroundStyle(posts.isEmpty ? OceanTheme.navy : .white)
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 14)
            .background {
                if !posts.isEmpty {
                    LinearGradient(colors: [.black.opacity(0.48), .clear], startPoint: .top, endPoint: .bottom)
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button(action: onCompose) {
                HStack(spacing: 12) {
                    Image(systemName: "square.and.pencil")
                        .font(.subheadline.weight(.semibold))
                    Text("Share a cleanup update…")
                        .font(.subheadline.weight(.medium))
                    Spacer(minLength: 0)
                    Image(systemName: "plus.circle.fill")
                        .font(.title2.weight(.semibold))
                }
                .foregroundStyle(OceanTheme.navy)
                .padding(.horizontal, 16)
                .frame(minHeight: 50)
                .background(OceanTheme.surface.opacity(0.96), in: Capsule())
                .overlay(Capsule().stroke(OceanTheme.border, lineWidth: 1))
                .shadow(color: .black.opacity(posts.isEmpty ? 0.08 : 0.2), radius: 10, y: 3)
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Create a community post")
            .accessibilityHint("Opens the post composer to share a cleanup update.")
            .padding(.horizontal, 18)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity)
            .background {
                if !posts.isEmpty {
                    LinearGradient(
                        colors: [.black.opacity(0.52), .black.opacity(0.12)],
                        startPoint: .bottom,
                        endPoint: .top
                    )
                    .ignoresSafeArea(edges: .bottom)
                } else {
                    OceanTheme.canvas
                }
            }
        }
        .onAppear {
            if selectedPostID == nil { selectedPostID = posts.first?.id }
        }
        .onChange(of: posts.map(\.id)) { _, ids in
            if selectedPostID.map(ids.contains) != true {
                selectedPostID = ids.first
            }
        }
    }
}

private struct FeedPostPage: View {
    @Environment(AppStore.self) private var store
    let post: CommunityPost
    let isActive: Bool

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottomLeading) {
                mediaView
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .background(Color(red: 0.04, green: 0.16, blue: 0.23))
                    .clipped()
                LinearGradient(
                    colors: [.clear, .black.opacity(0.1), .black.opacity(0.72)],
                    startPoint: .center,
                    endPoint: .bottom
                )
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .bottom, spacing: 12) {
                        VStack(alignment: .leading, spacing: 7) {
                            Text(post.author)
                                .font(.headline.weight(.bold))
                                .foregroundStyle(.white)
                            if !post.caption.isEmpty {
                                Text(post.caption)
                                    .font(.subheadline)
                                    .foregroundStyle(.white)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .lineLimit(5)
                            }
                            Text(post.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.76))
                        }
                        Spacer(minLength: 4)
                        VStack(spacing: 17) {
                            Button {
                                store.toggleLike(for: post.id)
                            } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: post.likedByViewer ? "heart.fill" : "heart")
                                        .font(.title2.weight(.semibold))
                                        .foregroundStyle(post.likedByViewer ? .pink : .white)
                                    Text("\(post.likes)")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.white)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(post.likedByViewer ? "Unlike post" : "Like post")
                            ShareLink(item: post.caption.isEmpty ? "Just Ocean Clean community post" : post.caption) {
                                Image(systemName: "square.and.arrow.up")
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 40, height: 40)
                            }
                            .accessibilityLabel("Share post")
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 26)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped()
        }
    }

    @ViewBuilder
    private var mediaView: some View {
        if let mediaURL = store.mediaURL(for: post.mediaFilename),
           let mediaKind = post.mediaKind {
            switch mediaKind {
            case .video:
                LoopingVideoPlayer(url: mediaURL, isPlaying: isActive)
            case .image:
                if let data = try? Data(contentsOf: mediaURL), let image = UIImage(data: data) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    unavailableMedia
                }
            }
        } else {
            VStack(spacing: 16) {
                Image(systemName: "water.waves")
                    .font(.system(size: 58, weight: .light))
                Text("JUST OCEAN CLEAN")
                    .font(.caption.weight(.bold))
                    .tracking(2)
            }
            .foregroundStyle(.white.opacity(0.85))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                LinearGradient(
                    colors: [OceanTheme.blue, OceanTheme.navy, OceanTheme.teal.opacity(0.85)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        }
    }

    private var unavailableMedia: some View {
        VStack(spacing: 8) {
            Image(systemName: "photo")
                .font(.largeTitle)
            Text("This media isn't available on this device.")
                .font(.caption)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(OceanTheme.navy)
    }
}

private struct LoopingVideoPlayer: UIViewRepresentable {
    let url: URL
    let isPlaying: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(url: url)
    }

    func makeUIView(context: Context) -> PlayerLayerView {
        let view = PlayerLayerView()
        view.playerLayer.player = context.coordinator.player
        context.coordinator.setPlaying(isPlaying)
        return view
    }

    func updateUIView(_ uiView: PlayerLayerView, context: Context) {
        context.coordinator.setPlaying(isPlaying)
    }

    static func dismantleUIView(_ uiView: PlayerLayerView, coordinator: Coordinator) {
        coordinator.stopAndRelease()
        uiView.playerLayer.player = nil
    }

    final class Coordinator {
        let player: AVQueuePlayer
        private var looper: AVPlayerLooper?

        init(url: URL) {
            player = AVQueuePlayer()
            player.isMuted = true
            let item = AVPlayerItem(url: url)
            looper = AVPlayerLooper(player: player, templateItem: item)
        }

        func setPlaying(_ isPlaying: Bool) {
            if isPlaying {
                player.play()
            } else {
                player.pause()
            }
        }

        func stopAndRelease() {
            player.pause()
            player.removeAllItems()
            looper = nil
        }
    }
}

private final class PlayerLayerView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }

    var playerLayer: AVPlayerLayer {
        layer as! AVPlayerLayer
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        playerLayer.videoGravity = .resizeAspectFill
    }
}
