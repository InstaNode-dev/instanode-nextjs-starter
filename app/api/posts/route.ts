import { NextRequest, NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";

export const dynamic = "force-dynamic";

type CreatePostBody = {
  title?: string;
  body?: string;
  userEmail?: string;
};

export async function GET(): Promise<NextResponse> {
  const posts = await prisma.post.findMany({
    orderBy: { createdAt: "desc" },
    include: { user: { select: { id: true, email: true } } },
    take: 100,
  });
  return NextResponse.json({ ok: true, posts });
}

export async function POST(req: NextRequest): Promise<NextResponse> {
  let payload: CreatePostBody;
  try {
    payload = (await req.json()) as CreatePostBody;
  } catch {
    return NextResponse.json(
      { ok: false, error: "invalid_json" },
      { status: 400 }
    );
  }

  const title = payload.title?.trim();
  const body = payload.body?.trim();
  const userEmail = payload.userEmail?.trim().toLowerCase();

  if (!title || !body || !userEmail) {
    return NextResponse.json(
      { ok: false, error: "title, body, and userEmail are required" },
      { status: 400 }
    );
  }

  const user = await prisma.user.upsert({
    where: { email: userEmail },
    update: {},
    create: { email: userEmail },
  });

  const post = await prisma.post.create({
    data: { title, body, userId: user.id },
    include: { user: { select: { id: true, email: true } } },
  });

  return NextResponse.json({ ok: true, post }, { status: 201 });
}
