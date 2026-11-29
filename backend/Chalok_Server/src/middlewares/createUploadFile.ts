import fs from "fs";
import path from "path";
import { Request } from "express";
import multer, { FileFilterCallback } from "multer";
import { BadRequestError } from "../utils/errors";

const createUploadFile = (destination: string) => {
  const storage = multer.diskStorage({
    destination: (_req, _file, callback) => {
      fs.mkdirSync(destination, { recursive: true });
      callback(null, destination);
    },
    filename: (_req, file, callback) => {
      const name = path.parse(file.originalname).name.replace(/[^a-zA-Z0-9-]/g, "-");
      const extension = path.extname(file.originalname).toLowerCase();
      callback(null, `${name}-${Date.now()}-${Math.round(Math.random() * 1e9)}${extension}`);
    },
  });

  const fileFilter = (
    _req: Request,
    file: Express.Multer.File,
    callback: FileFilterCallback,
  ) => {
    const allowed = /\.(jpg|jpeg|png|gif|webp|pdf)$/i;
    if (!allowed.test(path.extname(file.originalname))) {
      return callback(new BadRequestError("Only images and PDF files are allowed."));
    }
    if (!file.mimetype.startsWith("image/") && file.mimetype !== "application/pdf") {
      return callback(new BadRequestError("Invalid file MIME type."));
    }
    callback(null, true);
  };

  return multer({ storage, fileFilter, limits: { fileSize: 20 * 1024 * 1024 } });
};

export default createUploadFile;

