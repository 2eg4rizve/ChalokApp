import express, { Router } from "express";
import auth, { UserRole } from "../../middlewares/auth";
import createUploadImage from "../../middlewares/createUploadImage";
import garageController from "./garage.controller";
import idempotency from "../../middlewares/idempotency";

const router = express.Router();
const uploadLogo = createUploadImage("./uploads/garage/single");

router.post("/", auth(), idempotency(), uploadLogo.single("file"), garageController.createGarage);
router.get("/mine", auth(), garageController.getMyGarages);
router.get("/", auth(UserRole.ADMIN, UserRole.SUPER_ADMIN), garageController.getAllGarages);
router.patch("/:id/review", auth(UserRole.ADMIN, UserRole.SUPER_ADMIN), idempotency(), garageController.reviewGarage);
router.patch("/:id/status", auth(UserRole.ADMIN, UserRole.SUPER_ADMIN), idempotency(), garageController.setGarageStatus);
router.get("/:id", auth(), garageController.getGarage);
router.patch("/:id", auth(), idempotency(), uploadLogo.single("file"), garageController.updateGarage);
router.delete("/:id", auth(), idempotency(), garageController.deleteGarage);

export const garageRouter: Router = router;
