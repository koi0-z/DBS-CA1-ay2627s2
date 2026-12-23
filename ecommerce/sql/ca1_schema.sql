-- ============================================================
-- CA1 Additional Entities: review & comment
-- Pre-existing 5 tables (member_role, member, product,
-- sale_order, sale_order_item) remain completely unchanged.
-- ============================================================

DROP TABLE IF EXISTS public.comment CASCADE;
DROP TABLE IF EXISTS public.review CASCADE;

CREATE TABLE public.review (
    id SERIAL PRIMARY KEY,
    member_id INTEGER NOT NULL,
    product_id INTEGER NOT NULL,
    rating INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
    review_text TEXT NOT NULL CHECK (LENGTH(TRIM(review_text)) > 0),
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_review_member FOREIGN KEY (member_id)
        REFERENCES public.member(id) ON DELETE CASCADE,
    CONSTRAINT fk_review_product FOREIGN KEY (product_id)
        REFERENCES public.product(id) ON DELETE CASCADE,
    CONSTRAINT uq_review_member_product UNIQUE (member_id, product_id)
);

CREATE TABLE public.comment (
    id SERIAL PRIMARY KEY,
    review_id INTEGER NOT NULL,
    member_id INTEGER NOT NULL,
    parent_comment_id INTEGER NULL,
    comment_text TEXT NOT NULL CHECK (LENGTH(TRIM(comment_text)) > 0),
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_comment_review FOREIGN KEY (review_id)
        REFERENCES public.review(id) ON DELETE CASCADE,
    CONSTRAINT fk_comment_member FOREIGN KEY (member_id)
        REFERENCES public.member(id) ON DELETE CASCADE,
    CONSTRAINT fk_comment_parent FOREIGN KEY (parent_comment_id)
        REFERENCES public.comment(id) ON DELETE CASCADE
);

CREATE INDEX idx_review_member_id ON public.review(member_id);
CREATE INDEX idx_review_product_id ON public.review(product_id);
CREATE INDEX idx_comment_review_id ON public.comment(review_id);
CREATE INDEX idx_comment_parent_id ON public.comment(parent_comment_id);
