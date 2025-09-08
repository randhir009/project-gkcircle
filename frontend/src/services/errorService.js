export async function sendClientError(details) {
  console.error("client-error", details);
  try {
    await fetch(`${process.env.NEXT_PUBLIC_API_URL}/api/admin/log-client-error`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(details)
    });
  } catch (e) {
    console.error("Failed to send client error:", e);
  }
}
