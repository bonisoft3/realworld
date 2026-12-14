UPDATE article AS a
SET cover_url = '/img/insecure/plain/s3://mecha-objects/seed/' || cover.file
FROM (VALUES
    ('d3b00001-0000-4000-8000-000000000001'::uuid, 'https://images.unsplash.com/photo-1441974231531-c6227db76b6e?w=1200&q=80', '4ca0421c36aa81d67c808b0ae60f92affcb73632a24fbe9ac400850b018f23f5.jpg'),
    ('d3b00002-0000-4000-8000-000000000002'::uuid, 'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?w=1200&q=80', '901b11bca40ad96ee6e0e1815d1f9e483ebe42c23ef3ba45f95752a20c4a82f0.jpg'),
    ('d3b00003-0000-4000-8000-000000000003'::uuid, 'https://images.unsplash.com/photo-1470770841072-f978cf4d019e?w=1200&q=80', '76495d6914efe48ad0c5ac1f723a710c86276a9e09820e9d2ccf2d41c5c5ac9e.jpg'),
    ('d3b00004-0000-4000-8000-000000000004'::uuid, 'https://images.unsplash.com/photo-1455390582262-044cdead277a?w=1200&q=80', 'a47d0643c21d8d3e52263630e58c7b2cbf84600504f7de4e159eba6d6f1ed9ee.jpg'),
    ('d3b00005-0000-4000-8000-000000000005'::uuid, 'https://images.unsplash.com/photo-1481627834876-b7833e8f5570?w=1200&q=80', '466843b51905891b7b4efadaa32cbe46e064b33d44212f02e4f91fe42415e2c2.jpg'),
    ('d3b00006-0000-4000-8000-000000000006'::uuid, 'https://images.unsplash.com/photo-1500530855697-b586d89ba3ee?w=1200&q=80', 'c34db4a30bbe5bb14b9fc98717154d9bce531cdb2efda43a3f6238c860f3232b.jpg')
) AS cover(id, old_url, file)
WHERE a.id = cover.id AND a.cover_url = cover.old_url;
