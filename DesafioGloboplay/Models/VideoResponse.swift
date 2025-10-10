import Foundation

// MARK: - Estrutura principal da resposta de vídeos
struct VideoResponse: Decodable { 
    let results: [Video] // Lista de vídeos retornados
}

// MARK: - Estrutura de cada vídeo individual
struct Video: Decodable {
    let key: String       // Chave única do vídeo
    let name: String      // Nome do vídeo
    let site: String      // Site onde o vídeo está hospedado
    let type: String      // Tipo do vídeo
}
