import Foundation

/// `client.social` — profiles, feed, posts, conversations, social graph.
/// Largest resource in the SDK (27 methods).
public struct SocialResource {
    let transport: Transport

    // MARK: - Profiles

    public func getProfile(_ aliasOrId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/social/getprofile", query: ["alias": aliasOrId])
    }

    public func editProfile(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/social/editprofile", body: data)
    }

    public func checkAlias(_ alias: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/social/checkalias", query: ["alias": alias])
    }

    // MARK: - Feed / discovery

    public func getFeed(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/social/getfeed", query: params.isEmpty ? nil : params)
    }

    public func getTrends() async throws -> Any? {
        try await transport.request(method: "GET", path: "/social/gettrends")
    }

    public func whoToFollow() async throws -> Any? {
        try await transport.request(method: "GET", path: "/social/whotofollow")
    }

    public func search(_ query: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/social/search", query: ["q": query])
    }

    // MARK: - Notifications

    public func getNotifications(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/social/getnotifications", query: params.isEmpty ? nil : params)
    }

    // MARK: - Conversations / messages

    public func getConversationList() async throws -> Any? {
        try await transport.request(method: "GET", path: "/social/getconversationlist")
    }

    public func getConversation(_ conversationId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/social/loadconversation", query: ["conversation_id": conversationId])
    }

    public func sendMessage(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/social/sendmessage", body: data)
    }

    public func deleteMessage(_ messageId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/social/deletemessage", body: ["message_id": messageId])
    }

    // MARK: - Posts

    public func createPost(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/social/post", body: data)
    }

    public func getPost(_ postId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/social/getpost", query: ["post_id": postId])
    }

    public func deletePost(_ postId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/social/deletepost", body: ["post_id": postId])
    }

    public func pinPost(_ postId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/social/pinpost", body: ["post_id": postId])
    }

    // MARK: - Comments

    public func getComment(_ commentId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/social/getcomment", query: ["comment_id": commentId])
    }

    public func getComments(_ postId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/social/getcomments", query: ["post_id": postId])
    }

    public func deleteComment(_ commentId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/social/deletecomment", body: ["comment_id": commentId])
    }

    // MARK: - Media

    public func getMedia(_ mediaId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/social/getmedia", query: ["media_id": mediaId])
    }

    // MARK: - Social graph

    public func follow(_ aliasOrId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/social/follow", body: ["alias": aliasOrId])
    }

    public func getFollowers(_ aliasOrId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/social/followers", query: ["alias": aliasOrId])
    }

    public func getFollowing(_ aliasOrId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/social/following", query: ["alias": aliasOrId])
    }

    public func getFollowingProfiles(_ aliasOrId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/social/followingprofiles", query: ["alias": aliasOrId])
    }

    // MARK: - Engagement

    public func like(_ postId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/social/like", body: ["post_id": postId])
    }

    public func repost(_ postId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/social/repost", body: ["post_id": postId])
    }

    // MARK: - Moderation

    public func blockUser(_ aliasOrId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/social/blockuser", body: ["alias": aliasOrId])
    }
}
