import { betterAuth } from "better-auth";
import { prismaAdapter } from "better-auth/adapters/prisma";
import { prisma } from "./prisma";
import nodemailer from "nodemailer";

const transporter = nodemailer.createTransport({
  host: "smtp.gmail.com",
  port: 587,
  secure: false, // Use true for port 465, false for port 587
  auth: {
    user: process.env.APP_USER,
    pass: process.env.APP_PASS,
  },
});

const hasEmailCredentials = () => {
  const user = process.env.APP_USER?.trim();
  const password = process.env.APP_PASS?.trim();
  return Boolean(
    user &&
      password &&
      user !== "demo@gmail.com" &&
      !password.toLowerCase().includes("xxxx"),
  );
};

const handleMissingEmailConfiguration = (kind: string, url: string) => {
  if (hasEmailCredentials()) return false;
  if (process.env.NODE_ENV === "production") {
    throw new Error("Email delivery is not configured for production.");
  }
  console.warn(`[DEV EMAIL] ${kind}: ${url}`);
  return true;
};

export const auth = betterAuth({
  baseURL: process.env.BETTER_AUTH_URL,
  database: prismaAdapter(prisma, {
    provider: "postgresql", // or "mysql", "postgresql", ...etc
  }),
  trustedOrigins: [
    process.env.APP_URL,
    process.env.BETTER_AUTH_URL,
    process.env.MOBILE_APP_ORIGIN,
  ].filter(Boolean) as string[],
  user: {
    additionalFields: {
      nameBn: {
        type: "string",
        required: false,
      },
      phone: {
        type: "string",
        required: false,
      },
      role: {
        type: "string",
        defaultValue: "USER",
        required: false,
      },
      status: {
        type: "string",
        defaultValue: "ACTIVE",
        required: false,
      },
      garageId: {
        type: "string",
        required: false,
      },
    },
  },
  emailAndPassword: {
    enabled: true,
    autoSignIn: false,
    requireEmailVerification: true,
    revokeSessionsOnPasswordReset: true,
    resetPasswordTokenExpiresIn: 3600,
    sendResetPassword: async ({ user, url }) => {
      if (handleMissingEmailConfiguration("Password reset link", url)) return;
      // Do not block the response; this also reduces account-enumeration timing leaks.
      void transporter.sendMail({
        from: '"Chalok Application" <prismablog@ph.com>',
        to: user.email,
        subject: "Reset your Chalok password",
        html: `
          <div style="font-family:Arial,sans-serif;max-width:560px;margin:auto;padding:32px">
            <h2 style="color:#0D5C4B">Reset your password</h2>
            <p>Hello ${user.name},</p>
            <p>Use the button below to choose a new Chalok password. This link expires in one hour.</p>
            <p style="margin:28px 0"><a href="${url}" style="background:#0D5C4B;color:white;padding:12px 22px;border-radius:8px;text-decoration:none">Reset password</a></p>
            <p>If you did not request this, you can safely ignore this email.</p>
          </div>`,
      }).catch((error) => console.error("Password reset email failed:", error));
    },
  },
  emailVerification: {
    sendOnSignUp: true,
    autoSignInAfterVerification: true,
    sendVerificationEmail: async ({ user, url, token }, request) => {
      try {
        if (handleMissingEmailConfiguration("Email verification link", url)) return;
        const info = await transporter.sendMail({
          from: '"Chalok Application" <prismablog@ph.com>',
          to: user.email,
          subject: "Please verify your email!",
          html: `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Email Verification</title>
  <style>
    body {
      margin: 0;
      padding: 0;
      background-color: #f4f6f8;
      font-family: Arial, Helvetica, sans-serif;
    }

    .container {
      max-width: 600px;
      margin: 40px auto;
      background-color: #ffffff;
      border-radius: 8px;
      overflow: hidden;
      box-shadow: 0 4px 12px rgba(0, 0, 0, 0.05);
    }

    .header {
      background-color: #0f172a;
      color: #ffffff;
      padding: 20px;
      text-align: center;
    }

    .header h1 {
      margin: 0;
      font-size: 22px;
    }

    .content {
      padding: 30px;
      color: #334155;
      line-height: 1.6;
    }

    .content h2 {
      margin-top: 0;
      font-size: 20px;
      color: #0f172a;
    }

    .button-wrapper {
      text-align: center;
      margin: 30px 0;
    }

    .verify-button {
      background-color: #2563eb;
      color: #ffffff !important;
      padding: 14px 28px;
      text-decoration: none;
      font-weight: bold;
      border-radius: 6px;
      display: inline-block;
    }

    .verify-button:hover {
      background-color: #1d4ed8;
    }

    .footer {
      background-color: #f1f5f9;
      padding: 20px;
      text-align: center;
      font-size: 13px;
      color: #64748b;
    }

    .link {
      word-break: break-all;
      font-size: 13px;
      color: #2563eb;
    }
  </style>
</head>
<body>
  <div class="container">
    <!-- Header -->
    <div class="header">
      <h1>Chalok</h1>
    </div>

    <!-- Content -->
    <div class="content">
      <h2>Verify Your Email Address</h2>
      <p>
        Hello ${user.name} <br /><br />
        Thank you for registering on <strong>Chalok</strong>.
        Please confirm your email address to activate your account.
      </p>

      <div class="button-wrapper">
        <a href="${url}" class="verify-button">
          Verify Email
        </a>
      </div>

      <p>
        If the button doesn’t work, copy and paste the link below into your browser:
      </p>

      <p class="link">
        ${url}
      </p>

      <p>
        This verification link will expire soon for security reasons.
        If you did not create an account, you can safely ignore this email.
      </p>

      <p>
        Regards, <br />
        <strong>Chalok Team</strong>
      </p>
    </div>

    <!-- Footer -->
    <div class="footer">
      © 2025 Chalok Application. All rights reserved.
    </div>
  </div>
</body>
</html>
`,
        });

        console.log("Message sent:", info.messageId);
      } catch (err) {
        console.error(err);
        throw err;
      }
    },
  },

  socialProviders: {
    google: {
      prompt: "select_account consent",
      accessType: "offline",
      clientId: process.env.GOOGLE_CLIENT_ID as string,
      clientSecret: process.env.GOOGLE_CLIENT_SECRET as string,
    },
  },
});

//
// GOOGLE_CLIENT_ID
// GOOGLE_CLIENT_SECRET
