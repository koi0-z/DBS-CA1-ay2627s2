const reviewModel = require("../models/reviewModel");

const toIntOrNull = (val) => {
  if (val === undefined || val === null || val === "") return null;
  const n = Number(val);
  return Number.isInteger(n) ? n : NaN;
};

const handleDbError = (res, err) => {
  console.error("Review DB error:", err.message);
  if (err.code === "P0001" || err.code === "23505" || err.code === "23514" || err.code === "22P02") {
    return res.status(400).json({ success: false, message: err.message });
  }
  return res.status(500).json({ success: false, message: "Server error." });
};

const createReview = async (req, res) => {
  try {
    const memberId = req.user.id;
    const productId = toIntOrNull(req.body.productId);
    const rating = toIntOrNull(req.body.rating);
    const reviewText = req.body.reviewText ?? null;

    if (Number.isNaN(productId) || Number.isNaN(rating)) {
      return res.status(400).json({ success: false, message: "Product ID and rating must be valid integers." });
    }

    await reviewModel.createReview(memberId, productId, rating, reviewText);
    res.status(201).json({ success: true, message: "Review created successfully." });
  } catch (err) {
    handleDbError(res, err);
  }
};

const getMyReviews = async (req, res) => {
  try {
    const memberId = req.user.id;
    const reviews = await reviewModel.getReviewsByMember(memberId);
    res.json({ success: true, reviews });
  } catch (err) {
    handleDbError(res, err);
  }
};

const updateReview = async (req, res) => {
  try {
    const memberId = req.user.id;
    const reviewId = toIntOrNull(req.params.id ?? req.body.reviewId);
    const rating = toIntOrNull(req.body.rating);
    const reviewText = req.body.reviewText ?? null;

    if (Number.isNaN(reviewId) || Number.isNaN(rating)) {
      return res.status(400).json({ success: false, message: "Review ID and rating must be valid integers." });
    }

    await reviewModel.updateReview(reviewId, memberId, rating, reviewText);
    res.json({ success: true, message: "Review updated successfully." });
  } catch (err) {
    handleDbError(res, err);
  }
};

const deleteReview = async (req, res) => {
  try {
    const memberId = req.user.id;
    const reviewId = toIntOrNull(req.params.id ?? req.body.reviewId);

    if (Number.isNaN(reviewId)) {
      return res.status(400).json({ success: false, message: "Review ID must be a valid integer." });
    }

    await reviewModel.deleteReview(reviewId, memberId);
    res.json({ success: true, message: "Review and its associated comments deleted successfully." });
  } catch (err) {
    handleDbError(res, err);
  }
};

module.exports = {
  createReview,
  getMyReviews,
  updateReview,
  deleteReview,
};
