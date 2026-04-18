import { prisma } from "@/lib/prisma";

// Fetch directly on the server — no client-side fetch needed for the
// initial render. Revalidate every request during dev.
export const dynamic = "force-dynamic";

type PostWithAuthor = {
  id: string;
  title: string;
  body: string;
  createdAt: Date;
  user: { email: string };
};

async function getPosts(): Promise<PostWithAuthor[]> {
  try {
    return await prisma.post.findMany({
      orderBy: { createdAt: "desc" },
      include: { user: { select: { email: true } } },
      take: 50,
    });
  } catch {
    // DB not migrated yet or DATABASE_URL missing — render an empty list
    // so the page still works before `prisma migrate dev` has been run.
    return [];
  }
}

export default async function Home() {
  const posts = await getPosts();

  return (
    <main>
      <h1>instanode-nextjs-starter</h1>
      <p>
        Next.js 14 + Prisma + a Postgres database provisioned by a single curl
        call to <a href="https://instanode.dev">instanode.dev</a>. No Docker, no
        signup.
      </p>

      <h2>Create a post</h2>
      <pre>{`curl -X POST http://localhost:3000/api/posts \\
  -H 'Content-Type: application/json' \\
  -d '{"title":"hello","body":"world","userEmail":"me@example.com"}'`}</pre>

      <h2>Posts</h2>
      {posts.length === 0 ? (
        <div className="empty">
          No posts yet. Run <code>pnpm prisma migrate dev --name init</code>,
          then POST to <code>/api/posts</code>.
        </div>
      ) : (
        <ul>
          {posts.map((p) => (
            <li key={p.id}>
              <strong>{p.title}</strong>
              <div>{p.body}</div>
              <div className="meta">
                {p.user.email} · {new Date(p.createdAt).toLocaleString()}
              </div>
            </li>
          ))}
        </ul>
      )}

      <h2>Upgrade</h2>
      <p>
        Free databases last 24 hours. Keep yours permanently at{" "}
        <a href="https://instanode.dev/pricing.html">instanode.dev/pricing</a>.
      </p>
    </main>
  );
}
