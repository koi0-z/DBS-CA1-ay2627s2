-- ============================================================
-- ST0525 DBS CA1: Stored Procedures & User-Defined Functions
-- All validation, access control, filtering, sorting, grouping,
-- and aggregation logic is enforced directly inside PostgreSQL.
-- ============================================================

-- ------------------------------------------------------------
-- 1. create_review (Stored Procedure)
-- ------------------------------------------------------------
CREATE OR REPLACE PROCEDURE public.create_review(
    IN p_member_id INTEGER,
    IN p_product_id INTEGER,
    IN p_rating INTEGER,
    IN p_review_text TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_has_completed_order BOOLEAN;
BEGIN
    IF p_member_id IS NULL OR NOT EXISTS (
        SELECT 1 FROM public.member WHERE id = p_member_id
    ) THEN
        RAISE EXCEPTION 'Member does not exist.';
    END IF;

    IF p_product_id IS NULL OR NOT EXISTS (
        SELECT 1 FROM public.product WHERE id = p_product_id
    ) THEN
        RAISE EXCEPTION 'Product does not exist.';
    END IF;

    IF p_rating IS NULL OR p_rating < 1 OR p_rating > 5 THEN
        RAISE EXCEPTION 'Rating must be an integer between 1 and 5.';
    END IF;

    IF p_review_text IS NULL OR LENGTH(TRIM(p_review_text)) = 0 THEN
        RAISE EXCEPTION 'Review text cannot be empty.';
    END IF;

    -- Verify member has at least one COMPLETED order containing this product
    SELECT EXISTS (
        SELECT 1
        FROM public.sale_order so
        JOIN public.sale_order_item soi ON soi.sale_order_id = so.id
        WHERE so.member_id = p_member_id
          AND soi.product_id = p_product_id
          AND so.status = 'COMPLETED'
    ) INTO v_has_completed_order;

    IF NOT v_has_completed_order THEN
        RAISE EXCEPTION 'You can only review products from your completed orders.';
    END IF;

    -- Enforce one review per member per product (member can update existing review)
    IF EXISTS (
        SELECT 1 FROM public.review
        WHERE member_id = p_member_id AND product_id = p_product_id
    ) THEN
        RAISE EXCEPTION 'You have already reviewed this product. Please update your existing review instead.';
    END IF;

    INSERT INTO public.review (member_id, product_id, rating, review_text, created_at, updated_at)
    VALUES (p_member_id, p_product_id, p_rating, TRIM(p_review_text), CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);
END;
$$;

-- ------------------------------------------------------------
-- 2. update_review (Stored Procedure)
-- ------------------------------------------------------------
CREATE OR REPLACE PROCEDURE public.update_review(
    IN p_review_id INTEGER,
    IN p_member_id INTEGER,
    IN p_rating INTEGER,
    IN p_review_text TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_owner_id INTEGER;
BEGIN
    IF p_review_id IS NULL THEN
        RAISE EXCEPTION 'Review ID is required.';
    END IF;

    SELECT member_id INTO v_owner_id
    FROM public.review
    WHERE id = p_review_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Review not found.';
    END IF;

    IF p_member_id IS NULL OR v_owner_id <> p_member_id THEN
        RAISE EXCEPTION 'You are only allowed to update your own reviews.';
    END IF;

    IF p_rating IS NULL OR p_rating < 1 OR p_rating > 5 THEN
        RAISE EXCEPTION 'Rating must be an integer between 1 and 5.';
    END IF;

    IF p_review_text IS NULL OR LENGTH(TRIM(p_review_text)) = 0 THEN
        RAISE EXCEPTION 'Review text cannot be empty.';
    END IF;

    UPDATE public.review
    SET rating = p_rating,
        review_text = TRIM(p_review_text),
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_review_id
      AND member_id = p_member_id;
END;
$$;

-- ------------------------------------------------------------
-- 3. delete_review (Stored Procedure)
-- Deletes the review and all comments associated with it.
-- ------------------------------------------------------------
CREATE OR REPLACE PROCEDURE public.delete_review(
    IN p_review_id INTEGER,
    IN p_member_id INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_owner_id INTEGER;
BEGIN
    IF p_review_id IS NULL THEN
        RAISE EXCEPTION 'Review ID is required.';
    END IF;

    SELECT member_id INTO v_owner_id
    FROM public.review
    WHERE id = p_review_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Review not found.';
    END IF;

    IF p_member_id IS NULL OR v_owner_id <> p_member_id THEN
        RAISE EXCEPTION 'You are only allowed to delete your own reviews.';
    END IF;

    DELETE FROM public.comment WHERE review_id = p_review_id;
    DELETE FROM public.review WHERE id = p_review_id AND member_id = p_member_id;
END;
$$;

-- ------------------------------------------------------------
-- 4. get_reviews (User-Defined Function)
-- Retrieves all reviews belonging to a member.
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_reviews(
    p_member_id INTEGER
)
RETURNS TABLE (
    id INTEGER,
    member_id INTEGER,
    product_id INTEGER,
    product_name CHARACTER VARYING(255),
    rating INTEGER,
    review_text TEXT,
    created_at TIMESTAMP WITHOUT TIME ZONE,
    updated_at TIMESTAMP WITHOUT TIME ZONE
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_member_id IS NULL OR NOT EXISTS (
        SELECT 1 FROM public.member WHERE public.member.id = p_member_id
    ) THEN
        RAISE EXCEPTION 'Member does not exist.';
    END IF;

    RETURN QUERY
    SELECT
        r.id,
        r.member_id,
        r.product_id,
        p.name AS product_name,
        r.rating,
        r.review_text,
        r.created_at,
        r.updated_at
    FROM public.review r
    JOIN public.product p ON p.id = r.product_id
    WHERE r.member_id = p_member_id
    ORDER BY r.updated_at DESC, r.id DESC;
END;
$$;

