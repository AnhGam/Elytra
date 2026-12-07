-- Audit M3: tác giả ghi đè (upsert) hoặc xóa được ảnh của món đã duyệt → ảnh trên feed đổi mà không qua duyệt, hoặc vỡ ảnh.
-- App luôn upload tên file mới (<uid>/<ms>.<đuôi>, upsert mặc định false) nên không cần quyền UPDATE.
DROP POLICY IF EXISTS "Users update own recipe images" ON storage.objects;

-- Xóa: chỉ ảnh trong thư mục của mình VÀ không có món đã duyệt nào đang dùng.
-- So đuôi URL thay vì gọi storage_public_base() (hàm đã thu quyền của authenticated); submit_recipe đã kiểm phần đầu URL.
DROP POLICY IF EXISTS "Users delete own recipe images" ON storage.objects;
CREATE POLICY "Users delete own recipe images" ON storage.objects FOR DELETE TO authenticated
    USING (bucket_id = 'user-recipe-images' AND (storage.foldername(name))[1] = (SELECT auth.uid())::text
           AND NOT EXISTS (SELECT 1 FROM public.recipes r
                            WHERE r.status = 'approved'
                              AND right(r.image_url, length('/storage/v1/object/public/user-recipe-images/' || objects.name))
                                  = '/storage/v1/object/public/user-recipe-images/' || objects.name));
