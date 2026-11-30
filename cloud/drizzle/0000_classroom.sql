CREATE TABLE class_sessions (
  id TEXT PRIMARY KEY NOT NULL,
  classroom TEXT NOT NULL,
  expires_at INTEGER NOT NULL
);
--> statement-breakpoint
CREATE INDEX class_sessions_expiry ON class_sessions(classroom,expires_at);
--> statement-breakpoint
CREATE TABLE dialogue_usage (
  id INTEGER PRIMARY KEY NOT NULL,
  member TEXT NOT NULL,
  request_id TEXT,
  started_at INTEGER NOT NULL,
  active_until INTEGER NOT NULL,
  tokens INTEGER NOT NULL,
  UNIQUE(member,request_id)
);
--> statement-breakpoint
CREATE INDEX dialogue_usage_member_time ON dialogue_usage(member,started_at);
--> statement-breakpoint
CREATE INDEX dialogue_usage_started ON dialogue_usage(started_at);
--> statement-breakpoint
CREATE INDEX dialogue_usage_active ON dialogue_usage(active_until);
--> statement-breakpoint
CREATE TABLE admission_windows (
  bucket INTEGER NOT NULL,
  scope TEXT NOT NULL,
  attempts INTEGER NOT NULL,
  PRIMARY KEY(bucket,scope)
);
