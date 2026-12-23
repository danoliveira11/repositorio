-- Anexos de exemplo da campanha (23/12 b): o bucket campanhas-fotos passa a aceitar também
-- PDF, Word, Excel e PowerPoint, até 20 MB por arquivo. As permissões (políticas) não mudam.
update storage.buckets
set file_size_limit = 20971520,
    allowed_mime_types = array[
      'image/jpeg','image/png','image/webp','application/pdf',
      'application/msword','application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'application/vnd.ms-excel','application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'application/vnd.ms-powerpoint','application/vnd.openxmlformats-officedocument.presentationml.presentation']
where id = 'campanhas-fotos';
