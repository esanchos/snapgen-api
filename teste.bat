@REM python generate-grok-image.py --prompt "Misture todos os personagens em uma única cena, no meio do deserto. @image1 está sorrindo e @image2 está pensativo" --file hana.jpeg --file idol.jpeg

@REM python get-item-history.py --uuid aefbfc5e-7b9a-11f1-964f-1606b5d9d95c

@REM python wait_until_finish.py --uuid aefbfc5e-7b9a-11f1-964f-1606b5d9d95c

@REM python download.py --url "https://87c129bea46e5e69d2d92f9b9ef83ca8.r2.cloudflarestorage.com/geminigen-prd-upload-bucket/816491/generated_result/grok_image/aefbfc5e-7b9a-11f1-964f-1606b5d9d95c/20260709_133407_UTC_0.jpg?response-content-type=application%%2Foctet-stream&X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=08469da09882d0a162826c69312656fe%%2F20260709%%2Fauto%%2Fs3%%2Faws4_request&X-Amz-Date=20260709T141546Z&X-Amz-Expires=604800&X-Amz-SignedHeaders=host&X-Amz-Signature=3dffb81aac3c01e76792eaf89e8ffdbe7a252f156baed585a119e57c2e46fa8c"

@REM python file_to_base64.py --file hana.jpeg

@REM python snapgen_create_image.py --prompt "Um dragão majestoso pairando sobre uma cidade medieval ao pôr do sol" --output dragao.jpg

@REM python generate_grok_video.py --prompt "The astronaut walks through the jungle"

@REM python snapgen_create_video.py --prompt "close up no rosto da mulher sorrindo" --file "idol.jpeg"